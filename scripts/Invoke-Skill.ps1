<#
.SYNOPSIS
PowerShell runner for standalone skill repository llm-embedding-model-benchmarking.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/llm-embedding-model-benchmarking'
)

$ErrorActionPreference = 'Stop'
$SkillId = '190'
$SkillSlug = 'llm-embedding-model-benchmarking'
$RepoUrl = 'https://github.com/vbc-official/llm-embedding-model-benchmarking.git'

$RequiredInputs = @(
    @{ Field = 'Domain Corpus Sample'; Detail = 'Representative subset of production documents (500 to 10,000+ docs) with realistic formatting.' },
    @{ Field = 'Query-Relevance Pairs'; Detail = '50 to 300 real or expert-reviewed queries mapped to relevant `doc_id` or `chunk_id` ground truth.' },
    @{ Field = 'Candidate Models'; Detail = '2 to 5 embedding models (API and/or self-hosted) plus optional Matryoshka dimensions.' },
    @{ Field = 'Constraints'; Detail = 'Index memory ceiling, embedding latency/cost budget, and multilingual requirements.' }
)
$Checklist = @(
    'Domain query-relevance ground-truth dataset (JSONL).',
    'Automated retrieval benchmark script computing Recall@K, MRR, and nDCG.',
    'Comparison matrix across models, chunk sizes, and quantization settings.',
    'Selected index specification with pinned model/chunker version metadata.'
)

$WorkflowSteps = @(
    @{ Step = 'Build a Ground-Truth Retrieval Eval Set'; Actions = @('Collect real user search queries and pair each with 1 to 3 relevant source passages (plus hard negatives from similar topics).', 'Separate queries by type (keyword/ID lookup, conceptual question, multi-clause synthesis).') },
    @{ Step = 'Define the Experiment Matrix'; Actions = @('Vary chunk sizes (for example, 256, 512, 1,024 tokens) and contextual header enrichment across candidate embedding models.', 'Include dense-only and dense + BM25 hybrid configurations in the same matrix.') },
    @{ Step = 'Index and Run Reproducible Retrieval Sweeps'; Actions = @('Embed all corpus chunks per configuration using identical normalization and asymmetric query/document prefixes if required by the model.', 'Record indexing throughput, vector storage footprint, and query p95 latency.') },
    @{ Step = 'Compute Ranking Metrics per Query Slice'; Actions = @('Calculate `Recall@5`, `Recall@20`, `MRR@10`, and `nDCG@10` overall and broken down by query type.', 'Check whether Matryoshka dimension truncation (for example, 1536 -> 512 dims) or scalar quantization preserves >= 98% of `Recall@20`.') },
    @{ Step = 'Select Configuration and Lock Re-Indexing Plan'; Actions = @('Pick the configuration offering the best `Recall@20` and `nDCG@10` within storage and latency constraints.', 'Pin the exact `embedding_model_id` and `chunker_version` in index metadata so future upgrades trigger clean re-indexing.') }
)
$Rules = @(
    'Stage-1 Recall Priority: Optimize Stage-1 retrieval for `Recall@20` (>= 0.90) because a reranker can fix ordering, but cannot recover a chunk never retrieved.',
    'Prefix Consistency Rule: Always apply asymmetric instruction prefixes (such as `query: ` vs. `passage: `) exactly as specified by the embedding model card.',
    'Never Mix Embeddings: Never query an index with a different embedding model or dimension than the one used at ingestion time.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Benchmarking Embedding Models and Chunk Sizes on Domain Queries'
            Category = 'AI, LLM & Agent Engineering'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
