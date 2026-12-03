with import <nixpkgs> {};

let
in stdenv.mkDerivation rec {
  name = "gocd";
  env = buildEnv {
    name = name;
    paths = buildInputs;
  };
  buildInputs = [
    jq
    jsonnet
    gocd-agent
    gocd-server
  ];
  nativeBuildInputs = [
    ~/setup/bash/git_shortcuts.sh
    ~/setup/bash/shell_shortcuts.sh
    ~/setup/bash/nix_shortcuts.sh
  ];
  shellHook = ''
    export-var-or-default GOCD_WORK_DIR $HOME/gocd-work
    if [ ! -e $GOCD_WORK_DIR ]; then
        echo "WARNING: $GOCD_WORK_DIR does not exist"
    fi

    echo-export SERVER_WORK_DIR=$GOCD_WORK_DIR/gocd-server
    echo-export AGENT_WORK_DIR=$GOCD_WORK_DIR/gocd-agent/work
    echo-export GO_AGENT_LOG_DIR=$GOCD_WORK_DIR/gocd-agent/logs

    alias start-agent="${gocd-agent}/go-agent/agent.sh"
    alias start-server="${gocd-server}/go-server/server.sh"

    function start-gocd-locally() {
        mkdir -p $GOCD_WORK_DIR $SERVER_WORK_DIR $AGENT_WORK_DIR $GO_AGENT_LOG_DIR
        run-all ${gocd-agent}/go-agent/agent.sh ${gocd-server}/go-server/server.sh
    }

    echo-shortcuts ${__curPos.file}
  '';
}

