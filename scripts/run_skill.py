#!/usr/bin/env python3
"""Python runner and input validator for llm-embedding-model-benchmarking."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "190",
  "slug": "llm-embedding-model-benchmarking",
  "title": "Benchmarking Embedding Models and Chunk Sizes on Domain Queries",
  "description": "Benchmarks candidate embedding models, chunking granularities, and vector quantization settings against domain-specific query-document pairs using Recall@K, MRR, and nDCG.",
  "category": "AI, LLM & Agent Engineering",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Domain Corpus Sample",
      "detail": "Representative subset of production documents (500 to 10,000+ docs) with realistic formatting."
    },
    {
      "field": "Query-Relevance Pairs",
      "detail": "50 to 300 real or expert-reviewed queries mapped to relevant `doc_id` or `chunk_id` ground truth."
    },
    {
      "field": "Candidate Models",
      "detail": "2 to 5 embedding models (API and/or self-hosted) plus optional Matryoshka dimensions."
    },
    {
      "field": "Constraints",
      "detail": "Index memory ceiling, embedding latency/cost budget, and multilingual requirements."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Build a Ground-Truth Retrieval Eval Set",
      "actions": [
        "Collect real user search queries and pair each with 1 to 3 relevant source passages (plus hard negatives from similar topics).",
        "Separate queries by type (keyword/ID lookup, conceptual question, multi-clause synthesis)."
      ]
    },
    {
      "stepTitle": "Define the Experiment Matrix",
      "actions": [
        "Vary chunk sizes (for example, 256, 512, 1,024 tokens) and contextual header enrichment across candidate embedding models.",
        "Include dense-only and dense + BM25 hybrid configurations in the same matrix."
      ]
    },
    {
      "stepTitle": "Index and Run Reproducible Retrieval Sweeps",
      "actions": [
        "Embed all corpus chunks per configuration using identical normalization and asymmetric query/document prefixes if required by the model.",
        "Record indexing throughput, vector storage footprint, and query p95 latency."
      ]
    },
    {
      "stepTitle": "Compute Ranking Metrics per Query Slice",
      "actions": [
        "Calculate `Recall@5`, `Recall@20`, `MRR@10`, and `nDCG@10` overall and broken down by query type.",
        "Check whether Matryoshka dimension truncation (for example, 1536 -> 512 dims) or scalar quantization preserves >= 98% of `Recall@20`."
      ]
    },
    {
      "stepTitle": "Select Configuration and Lock Re-Indexing Plan",
      "actions": [
        "Pick the configuration offering the best `Recall@20` and `nDCG@10` within storage and latency constraints.",
        "Pin the exact `embedding_model_id` and `chunker_version` in index metadata so future upgrades trigger clean re-indexing."
      ]
    }
  ],
  "rules": [
    "Stage-1 Recall Priority: Optimize Stage-1 retrieval for `Recall@20` (>= 0.90) because a reranker can fix ordering, but cannot recover a chunk never retrieved.",
    "Prefix Consistency Rule: Always apply asymmetric instruction prefixes (such as `query: ` vs. `passage: `) exactly as specified by the embedding model card.",
    "Never Mix Embeddings: Never query an index with a different embedding model or dimension than the one used at ingestion time."
  ],
  "pitfalls": [
    "Picking an embedding model solely from global leaderboard rank without testing on internal domain jargon.",
    "Measuring only `Top-1` similarity instead of `Recall@10` / `Recall@20` before reranking.",
    "Changing chunk size and embedding model simultaneously without isolating which variable drove the metric change."
  ],
  "checklist": [
    "Domain query-relevance ground-truth dataset (JSONL).",
    "Automated retrieval benchmark script computing Recall@K, MRR, and nDCG.",
    "Comparison matrix across models, chunk sizes, and quantization settings.",
    "Selected index specification with pinned model/chunker version metadata."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
