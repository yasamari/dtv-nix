{
  lib,
  callPackage,
  buildDotnetModule,
}:
let
  common = callPackage ./common.nix { };
in
buildDotnetModule {
  pname = "amatsukaze-dotnet";
  inherit (common)
    version
    src
    nugetDeps
    dotnetBuildFlags
    ;

  projectFile = [
    "AmatsukazeServerCLI/AmatsukazeServerCLI.csproj"
    "ScriptCommand/ScriptCommand.csproj"
    "AmatsukazeAddTask/AmatsukazeAddTask.csproj"
  ];

  dotnet-sdk = common.dotnetSdk;
  dotnet-runtime = common.dotnetRuntime;

  enableParallelBuilding = false;
  selfContainedBuild = false;
  dontDotnetFixup = true;

  postPatch = common.dotnetVersionPatch;

  meta = with lib; {
    description = "Amatsukaze .NET CLI components (ServerCLI, ScriptCommand, AddTask)";
    homepage = "https://github.com/rigaya/Amatsukaze";
    license = licenses.mit;
    platforms = [ "x86_64-linux" ];
  };
}
