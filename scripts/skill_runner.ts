import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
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
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
