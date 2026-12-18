#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="190"
SKILL_SLUG="llm-embedding-model-benchmarking"
REPO_URL="https://github.com/vbc-official/llm-embedding-model-benchmarking.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Domain Corpus Sample" "Representative subset of production documents (500 to 10,000+ docs) with realistic formatting."
  printf '  - %s: %s\n' "Query-Relevance Pairs" "50 to 300 real or expert-reviewed queries mapped to relevant `doc_id` or `chunk_id` ground truth."
  printf '  - %s: %s\n' "Candidate Models" "2 to 5 embedding models (API and/or self-hosted) plus optional Matryoshka dimensions."
  printf '  - %s: %s\n' "Constraints" "Index memory ceiling, embedding latency/cost budget, and multilingual requirements."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Domain query-relevance ground-truth dataset (JSONL)."
  printf '%s\n' "2. [ ] Automated retrieval benchmark script computing Recall@K, MRR, and nDCG."
  printf '%s\n' "3. [ ] Comparison matrix across models, chunk sizes, and quantization settings."
  printf '%s\n' "4. [ ] Selected index specification with pinned model/chunker version metadata."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
