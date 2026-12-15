{
  lib,
  stdenv,
  callPackage,
  makeWrapper,
  nicojk_ass,
  ffmpeg_6,
  x264,
  x265,
  svt-av1,
  qsvenc,
  nvenc,
  gpac,
  mkvtoolnix,
  l-smash,
  tsreplace,
  tsreadex,
  psisiarc,
  b24tovtt,
  chapter_exe,
  join_logo_scp,
  fdk-aac-encoder,
  opus-tools,
  whisper-cpp,
  python3,
  avisynthplus-cuda,
  avisynthcudafilters,
  nnedi3,
  masktools,
  mvtools,
  rgtools,
  yadifmod2,
  tivtc,
  nix-update-script,
}:
let
  common = callPackage ./common.nix { };
  inherit (common) version src dotnetRuntime;

  native = callPackage ./native.nix { };
  dotnet = callPackage ./dotnet.nix { };
  webui = callPackage ./webui.nix { };

  runtimeTools = [
    ffmpeg_6
    x264
    x265
    svt-av1
    qsvenc
    nvenc
    gpac
    mkvtoolnix
    l-smash
    tsreplace
    tsreadex
    psisiarc
    b24tovtt
    chapter_exe
    join_logo_scp
    fdk-aac-encoder
    opus-tools
    whisper-cpp
    python3
  ];

  avisynthPlugins = [
    avisynthplus-cuda
    avisynthcudafilters
    nnedi3
    masktools
    mvtools
    rgtools
    yadifmod2
    tivtc
  ];

  runtimePath = lib.makeBinPath ([ dotnetRuntime ] ++ runtimeTools);
  cudaDriverLibraryPath = "/run/opengl-driver/lib:/run/opengl-driver-32/lib";
in
stdenv.mkDerivation {
  pname = "amatsukaze";
  inherit version src;

  strictDeps = true;
  dontConfigure = true;
  dontBuild = true;

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall

    exeDir="$out/lib/amatsukaze/exe_files"
    shareDir="$out/share/amatsukaze"

    mkdir -p "$out/bin" "$exeDir" "$shareDir"

    cp -a "${dotnet}/lib/${dotnet.pname}/." "$exeDir/"
    chmod -R u+w "$exeDir"

    # The WebUI is built as a separate derivation; the server expects its
    # static files at <apphost-dir>/wwwroot, so link them in.
    ln -s "${webui}/share/amatsukaze-webui" "$exeDir/wwwroot"

    cp -a "${native}/lib/libAmatsukaze.so" "$exeDir/"
    cp -a "${native}/bin/AmatsukazeCLI" "$exeDir/"
    cp -a "${native}/bin/AmatsukazeGenLogo" "$exeDir/"

    cp -a defaults/. "$shareDir/"
    mkdir -p "$shareDir/scripts"
    cp -a scripts/. "$shareDir/scripts/"
    cp -a "${join_logo_scp}/share/join_logo_scp/JL" "$shareDir/JL"

    # 1.1.1.7 dropped scripts/nicojk_ass.py; the CLI now looks for a
    # nicojk_ass executable next to itself (exe_files/nicojk_ass).
    ln -s "${nicojk_ass}/bin/nicojk_ass" "$exeDir/nicojk_ass"
    ln -s "$exeDir/nicojk_ass" "$out/bin/nicojk_ass"

    mkdir -p "$exeDir/plugins64"
    cp -a defaults/exe_files/plugins64/. "$exeDir/plugins64/"
    cp -a defaults/exe_files/ch_sid.txt "$exeDir/"

    shopt -s nullglob
    for pluginPath in ${lib.concatMapStringsSep " " (p: ''"${p}/lib/avisynth"'') avisynthPlugins}; do
      if [ -d "$pluginPath" ]; then
        for plugin in "$pluginPath"/*.so*; do
          ln -sf "$plugin" "$exeDir/plugins64/"
        done
      fi
    done

    ln -sf "${masktools}/lib/avisynth/libmasktools2.so" "$exeDir/plugins64/mt_masktools.so"

    # Wrappers
    makeWrapper "$exeDir/AmatsukazeCLI" "$out/bin/AmatsukazeCLI" \
      --prefix LD_LIBRARY_PATH : "${cudaDriverLibraryPath}" \
      --prefix PATH : "${runtimePath}"

    makeWrapper "$exeDir/AmatsukazeGenLogo" "$out/bin/AmatsukazeGenLogo" \
      --prefix LD_LIBRARY_PATH : "${cudaDriverLibraryPath}"

    makeWrapper "$exeDir/AmatsukazeServerCLI" "$out/bin/AmatsukazeServerCLI" \
      --prefix LD_LIBRARY_PATH : "${cudaDriverLibraryPath}" \
      --prefix PATH : "$out/bin:${runtimePath}" \
      --set DOTNET_ROOT "${dotnetRuntime}/share/dotnet"

    makeWrapper "$exeDir/ScriptCommand" "$out/bin/ScriptCommand" \
      --set DOTNET_ROOT "${dotnetRuntime}/share/dotnet"

    makeWrapper "$exeDir/AmatsukazeAddTask" "$out/bin/AmatsukazeAddTask" \
      --set DOTNET_ROOT "${dotnetRuntime}/share/dotnet"

    ln -s "$exeDir/libAmatsukaze.so" "$out/lib/libAmatsukaze.so"

    runHook postInstall
  '';

  passthru = {
    inherit native dotnet webui;
    updateScript = nix-update-script {
      extraArgs = [
        "--flake"
        "--version=stable"
        "--override-filename"
        "packages/apps/amatsukaze/common.nix"
      ];
    };
  };

  meta = with lib; {
    description = "Linux build of Amatsukaze server and CLI tools";
    homepage = "https://github.com/rigaya/Amatsukaze";
    changelog = "https://github.com/rigaya/Amatsukaze/releases/tag/${version}";
    license = licenses.mit;
    maintainers = [ ];
    mainProgram = "AmatsukazeServerCLI";
    platforms = [ "x86_64-linux" ];
  };
}
