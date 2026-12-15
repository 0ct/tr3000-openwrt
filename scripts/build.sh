#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$(id -u)" -eq 0 ]]; then
	echo "Run the OpenWrt build as an unprivileged user." >&2
	exit 1
fi

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work_root="${1:-${RUNNER_TEMP:-/tmp}/tr3000-build}"
out_dir="${2:-${repo_root}/out}"
download_cache="${OPENWRT_DL_DIR:-${work_root}/openwrt-dl}"
OPENWRT_RELEASE="${OPENWRT_RELEASE:-$(sed -n 's/^OPENWRT_RELEASE=//p' "${repo_root}/versions.env")}"
ISTORE_COMMIT="$(sed -n 's/^ISTORE_COMMIT=//p' "${repo_root}/versions.env")"
MAOFAN_COMMIT="$(sed -n 's/^MAOFAN_COMMIT=//p' "${repo_root}/versions.env")"

openwrt_dir="${work_root}/openwrt"
maofan_dir="${work_root}/luci-theme-maofan"
mkdir -p "${work_root}" "${out_dir}"
if [[ "${out_dir}" != /* ]]; then
	out_dir="${repo_root}/${out_dir}"
	mkdir -p "${out_dir}"
fi
out_dir="$(cd "${out_dir}" && pwd)"
rm -rf "${openwrt_dir}" "${maofan_dir}"

git clone --depth 1 --branch "${OPENWRT_RELEASE}" https://github.com/openwrt/openwrt.git "${openwrt_dir}"
openwrt_commit="$(git -C "${openwrt_dir}" rev-parse HEAD)"
git clone --filter=blob:none https://github.com/huladabang/luci-theme-maofan.git "${maofan_dir}"
git -C "${maofan_dir}" checkout --detach "${MAOFAN_COMMIT}"

printf 'src-git istore https://github.com/linkease/istore.git^%s\n' "${ISTORE_COMMIT}" >> "${openwrt_dir}/feeds.conf.default"
sed -i \
	-e 's#https://git.openwrt.org/feed/packages.git#https://github.com/openwrt/packages.git#' \
	-e 's#https://git.openwrt.org/project/luci.git#https://github.com/openwrt/luci.git#' \
	-e 's#https://git.openwrt.org/feed/routing.git#https://github.com/openwrt/routing.git#' \
	-e 's#https://git.openwrt.org/feed/telephony.git#https://github.com/openwrt/telephony.git#' \
	"${openwrt_dir}/feeds.conf.default"
mkdir -p "${download_cache}"
rm -rf "${openwrt_dir}/dl"
ln -s "${download_cache}" "${openwrt_dir}/dl"
mkdir -p "${openwrt_dir}/package/maofan"
cp -a "${maofan_dir}/packages/luci-theme-maofan" "${openwrt_dir}/package/maofan/"
install -D -m 0755 "${repo_root}/files/etc/uci-defaults/99-tr3000-luci-defaults" \
	"${openwrt_dir}/files/etc/uci-defaults/99-tr3000-luci-defaults"

cd "${openwrt_dir}"
./scripts/feeds update -a
./scripts/feeds install -d y -p luci luci luci-compat
./scripts/feeds install -d y -p istore luci-app-store
./scripts/feeds install -d y -p packages xz-utils
cp "${repo_root}/config/seed.config" .config
if [[ -n "${CCACHE_DIR:-}" ]]; then
	printf 'CONFIG_CCACHE_DIR="%s"\n' "${CCACHE_DIR}" >> .config
fi
CCACHE_DIR="${CCACHE_DIR:-${work_root}/ccache}" make defconfig
make diffconfig > "${out_dir}/diffconfig"
cp .config "${out_dir}/final.config"
grep -E '^(CONFIG_PACKAGE_(luci|luci-app-store|luci-compat|luci-i18n-base-zh-cn|luci-theme-maofan|xz-utils)|# CONFIG_PACKAGE_(luci|luci-app-store|luci-compat|luci-i18n-base-zh-cn|luci-theme-maofan|xz-utils))' .config > "${out_dir}/package-selection.txt" || true
for package in luci-app-store luci-compat luci-i18n-base-zh-cn luci-theme-maofan xz-utils; do
	grep -qx "CONFIG_PACKAGE_${package}=y" .config || {
		echo "Required package missing from final config: ${package}" >&2
		cat "${out_dir}/package-selection.txt" >&2
		grep -n -A18 -B3 "PACKAGE_${package}" tmp/.config-package.in >&2 || true
		exit 1
	}
done
grep -qx 'CONFIG_LUCI_LANG_zh_Hans=y' .config || {
	echo 'Simplified Chinese LuCI language selection missing from final config' >&2
	exit 1
}
make download -j"${DOWNLOAD_JOBS:-8}"
CCACHE_DIR="${CCACHE_DIR:-${work_root}/ccache}" make -j"${BUILD_JOBS:-$(nproc)}" V=s 2>&1 | tee "${out_dir}/build.log"
grep -i 'warning:' "${out_dir}/build.log" > "${out_dir}/build-diagnostics.txt" || true
warning_count=$(wc -l < "${out_dir}/build-diagnostics.txt" | tr -d ' ')

mapfile -t images < <(find bin/targets/mediatek/filogic -maxdepth 1 -type f -name '*cudy_tr3000-256mb-v1*sysupgrade.bin' -print)
if [[ "${#images[@]}" -ne 1 ]]; then
	printf 'Expected one TR3000 256MB sysupgrade image, found %s\n' "${#images[@]}" >&2
	exit 1
fi

image="${images[0]}"
tar -tf "${image}" > "${out_dir}/image-contents.txt"
grep -q '/CONTROL$' "${out_dir}/image-contents.txt"
grep -q '/kernel$' "${out_dir}/image-contents.txt"
grep -q '/root$' "${out_dir}/image-contents.txt"
control_entry="$(grep '/CONTROL$' "${out_dir}/image-contents.txt")"
tar -xOf "${image}" "${control_entry}" > "${out_dir}/image-control.txt"
grep -qx 'BOARD=cudy_tr3000-256mb-v1' "${out_dir}/image-control.txt"
cp "${image}" "${out_dir}/"
cp bin/targets/mediatek/filogic/config.buildinfo "${out_dir}/"
cp bin/targets/mediatek/filogic/version.buildinfo "${out_dir}/"
cp bin/targets/mediatek/filogic/feeds.buildinfo "${out_dir}/"
mapfile -t package_manifests < <(find bin/targets/mediatek/filogic -maxdepth 1 -type f -name 'openwrt-*.manifest' -print)
if [[ "${#package_manifests[@]}" -ne 1 ]]; then
	printf 'Expected one target package manifest, found %s\n' "${#package_manifests[@]}" >&2
	exit 1
fi
cp "${package_manifests[0]}" "${out_dir}/packages.manifest"

{
	printf 'openwrt_release=%s\n' "${OPENWRT_RELEASE}"
	printf 'openwrt_commit=%s\n' "${openwrt_commit}"
	printf 'istore_commit=%s\n' "${ISTORE_COMMIT}"
	printf 'maofan_commit=%s\n' "${MAOFAN_COMMIT}"
	printf 'target=mediatek/filogic/cudy_tr3000-256mb-v1\n'
	printf 'device_compat=cudy,tr3000-256mb-v1\n'
	printf 'image=%s\n' "$(basename "${image}")"
	printf 'warning_lines=%s\n' "${warning_count}"
	printf 'built_at_utc=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
	if [[ -n "${GITHUB_RUN_ID:-}" ]]; then
		printf 'github_run_id=%s\n' "${GITHUB_RUN_ID}"
		printf 'github_run_attempt=%s\n' "${GITHUB_RUN_ATTEMPT}"
		printf 'github_run_url=%s/actions/runs/%s\n' "${GITHUB_SERVER_URL}/${GITHUB_REPOSITORY}" "${GITHUB_RUN_ID}"
	fi
} > "${out_dir}/manifest.txt"

(cd "${out_dir}" && shasum -a 256 ./*.bin > SHA256SUMS)
