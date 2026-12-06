set -uo pipefail
DIR="${RUNNER_TOOL_CACHE}/maui-dotnet/x64/bin"
if [ ! -x "${DIR}/dotnet" ]; then echo "No repository SDK was installed."; exit 0; fi
PROVISION=/tmp/gh-aw/autopilot/provision
export GRADLE_USER_HOME=/tmp/gh-aw/autopilot/gradle-home
export XamarinBuildDownloadDir=/tmp/gh-aw/autopilot/xbd-cache/
mkdir -p "${GRADLE_USER_HOME}" "${XamarinBuildDownloadDir}"
echo "GRADLE_USER_HOME=${GRADLE_USER_HOME}" >> "${GITHUB_ENV}"
echo "XamarinBuildDownloadDir=${XamarinBuildDownloadDir}" >> "${GITHUB_ENV}"
if [ -n "${JAVA_HOME_21_X64:-}" ]; then
  export JAVA_HOME="${JAVA_HOME_21_X64}"
  echo "JAVA_HOME=${JAVA_HOME}" >> "${GITHUB_ENV}"
fi
git worktree add --detach "${PROVISION}" "refs/remotes/origin/${BASE_REF}" || exit 0
START=$(date +%s)
if ( cd "${PROVISION}" && DOTNET_MULTILEVEL_LOOKUP=0 "${DIR}/dotnet" build src/DotNet/DotNet.csproj \
       -p:InstallDotNet=false -p:DotNetDirectory="${DIR}/" -nodeReuse:false -v:minimal -nologo ); then
  WARM=src/Controls/Maps/src/Controls.Maps.csproj
  TFM="$(cd "${PROVISION}" && "${DIR}/dotnet" msbuild "${WARM}" -getProperty:TargetFrameworks 2>/dev/null \
    | tr ';' '\n' | grep -E -- '-android[0-9]' | head -n 1)"
  if [ -n "${TFM}" ]; then
    ( cd "${PROVISION}" && "${DIR}/dotnet" build "${WARM}" -f "${TFM}" \
        -nodeReuse:false -v:minimal -nologo -clp:ErrorsOnly ) || echo "::warning::The Android warm-up build for ${TFM} failed."
  fi
else
  echo "::warning::Android workload provisioning failed; fix rounds keep the plain SDK."
fi
"${DIR}/dotnet" build-server shutdown > /dev/null 2>&1 || true
git worktree remove --force "${PROVISION}" || true
echo "Provisioning took $(( $(date +%s) - START ))s; SDK $(du -sh "${DIR}" | cut -f1), Gradle cache $(du -sh "${GRADLE_USER_HOME}" | cut -f1), download cache $(du -sh "${XamarinBuildDownloadDir}" | cut -f1)."
"${DIR}/dotnet" workload list
