---
name: llm-embedding-model-benchmarking
description: >-
  Use when: Selecting an embedding model for a specialized domain (legal, medical, code, multilingual, or enterprise acronyms) instead of trusting generic MTEB leaderboard scores. Benchmarks candidate embedding models, chunking granularities, and vector quantization settings against domain-specific query-document pairs using Recall@K, MRR, and nDCG. Produces: Domain query-relevance ground-truth dataset (JSONL). | Kích hoạt khi cần: Đánh giá Model Embedding và kích thước Chunk theo truy vấn miền - Đo kiểm các model embedding ứng viên, độ mịn chia đoạn và lượng tử hóa vector trên tập cặp truy vấn-tài liệu chuyên ngành bằng chỉ số Recall@K, MRR và nDCG..
---

# Benchmarking Embedding Models and Chunk Sizes on Domain Queries (Đánh giá Model Embedding và kích thước Chunk theo truy vấn miền)

> **Language Rule / Quy tắc ngôn ngữ:** Respond in the user's language (English or Vietnamese) or bilingually when requested.
> **Category / Danh mục:** AI, LLM & Agent Engineering | **Repository:** `vbc-official/llm-embedding-model-benchmarking`
> **VI Summary:** Đo kiểm các model embedding ứng viên, độ mịn chia đoạn và lượng tử hóa vector trên tập cặp truy vấn-tài liệu chuyên ngành bằng chỉ số Recall@K, MRR và nDCG.

## 1. When to Use / Khi nào kích hoạt
- Selecting an embedding model for a specialized domain (legal, medical, code, multilingual, or enterprise acronyms) instead of trusting generic MTEB leaderboard scores.
- Tuning chunk size and overlap systematically to maximize retrieval recall without inflating prompt tokens.
- Evaluating whether dimensionality reduction (Matryoshka) or int8/binary quantization hurts domain retrieval accuracy.

## 2. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn
- Public MTEB averages rarely predict performance on your internal jargon, short queries, or document structure.
- Benchmark retrieval metrics (`Recall@K`, `MRR`, `nDCG@K`) independently from end-to-end LLM generation.
- Evaluate the full retrieval stack: chunk size + contextual prefix + embedding model + hybrid BM25 fusion.
- Include negative/unanswerable queries and hard-negative distractors to measure true discrimination.

## 3. Required Inputs / Dữ liệu đầu vào
| Input Field | Requirement & Format |
| :--- | :--- |
| **Domain Corpus Sample** | Representative subset of production documents (500 to 10,000+ docs) with realistic formatting. |
| **Query-Relevance Pairs** | 50 to 300 real or expert-reviewed queries mapped to relevant `doc_id` or `chunk_id` ground truth. |
| **Candidate Models** | 2 to 5 embedding models (API and/or self-hosted) plus optional Matryoshka dimensions. |
| **Constraints** | Index memory ceiling, embedding latency/cost budget, and multilingual requirements. |

## 4. Step-by-Step Workflow / Quy trình thực hiện
### Step 1: Build a Ground-Truth Retrieval Eval Set
  - Collect real user search queries and pair each with 1 to 3 relevant source passages (plus hard negatives from similar topics).
  - Separate queries by type (keyword/ID lookup, conceptual question, multi-clause synthesis).

### Step 2: Define the Experiment Matrix
  - Vary chunk sizes (for example, 256, 512, 1,024 tokens) and contextual header enrichment across candidate embedding models.
  - Include dense-only and dense + BM25 hybrid configurations in the same matrix.

### Step 3: Index and Run Reproducible Retrieval Sweeps
  - Embed all corpus chunks per configuration using identical normalization and asymmetric query/document prefixes if required by the model.
  - Record indexing throughput, vector storage footprint, and query p95 latency.

### Step 4: Compute Ranking Metrics per Query Slice
  - Calculate `Recall@5`, `Recall@20`, `MRR@10`, and `nDCG@10` overall and broken down by query type.
  - Check whether Matryoshka dimension truncation (for example, 1536 -> 512 dims) or scalar quantization preserves >= 98% of `Recall@20`.

### Step 5: Select Configuration and Lock Re-Indexing Plan
  - Pick the configuration offering the best `Recall@20` and `nDCG@10` within storage and latency constraints.
  - Pin the exact `embedding_model_id` and `chunker_version` in index metadata so future upgrades trigger clean re-indexing.

## 5. Rules, Formulas & Guardrails / Quy tắc kiểm soát
- Stage-1 Recall Priority: Optimize Stage-1 retrieval for `Recall@20` (>= 0.90) because a reranker can fix ordering, but cannot recover a chunk never retrieved.
- Prefix Consistency Rule: Always apply asymmetric instruction prefixes (such as `query: ` vs. `passage: `) exactly as specified by the embedding model card.
- Never Mix Embeddings: Never query an index with a different embedding model or dimension than the one used at ingestion time.

## 6. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu
### Common Pitfalls to Avoid
- [!] Picking an embedding model solely from global leaderboard rank without testing on internal domain jargon.
- [!] Measuring only `Top-1` similarity instead of `Recall@10` / `Recall@20` before reranking.
- [!] Changing chunk size and embedding model simultaneously without isolating which variable drove the metric change.

### Verification Checklist
- [ ] Domain query-relevance ground-truth dataset (JSONL).
- [ ] Automated retrieval benchmark script computing Recall@K, MRR, and nDCG.
- [ ] Comparison matrix across models, chunk sizes, and quantization settings.
- [ ] Selected index specification with pinned model/chunker version metadata.
