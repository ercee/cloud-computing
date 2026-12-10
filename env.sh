# Source this in every shell for this project: `source ./env.sh`
# Keeps work-account CLI state (AWS ALKS, GHE gh login, git email) out.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
for v in $(env | grep -oE '^(AWS|ARM|AZURE|GOOGLE|GH|GITHUB|TF)_[A-Z0-9_]*' ); do unset "$v"; done
export AWS_CONFIG_FILE="$ROOT/.isolated/aws/config"
export AWS_SHARED_CREDENTIALS_FILE="$ROOT/.isolated/aws/credentials"
export AWS_DEFAULT_REGION=eu-west-1
export AZURE_CONFIG_DIR="$ROOT/.isolated/azure"
export GH_CONFIG_DIR="$ROOT/.isolated/gh"
export GIT_CONFIG_GLOBAL="$ROOT/.isolated/gitconfig"
export PS1="(masters) ${PS1:-%~ %# }"
echo "isolated env active: $ROOT"
