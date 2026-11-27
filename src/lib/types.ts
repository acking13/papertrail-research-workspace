export const categories = [
  'Novelty Improvements',
  'Literature Review Improvements',
  'Major Problems',
  'Improvement Opportunities',
  'New Scientific References',
] as const

export type Category = (typeof categories)[number]
export const statuses = ['Not Started', 'In Progress', 'Submitted', 'Under Review', 'Accepted', 'Rejected', 'Completed'] as const
export type Status = (typeof statuses)[number]

export type Researcher = {
  id: string
  display_name: string
  role: 'researcher' | 'admin'
}

export type Finding = {
  id: string
  author_id: string
  claimed_by: string | null
  category: Category
  title: string
  details: Record<string, string>
  status: Status
  severity: string | null
  section: string | null
  merged_into: string | null
  created_at: string
  updated_at: string
  researcher?: Researcher
  claimant?: Researcher | null
}

export type Comment = {
  id: string
  finding_id: string
  author_id: string
  body: string
  created_at: string
  researcher?: Researcher
}

export type ManuscriptReference = {
  id: string
  title: string
  doi: string | null
  authors: string | null
  year: number | null
  journal: string | null
  created_at: string
}

export type FindingHistory = {
  id: string
  finding_id: string
  editor_id: string
  before: Record<string, unknown>
  after: Record<string, unknown>
  created_at: string
  editor?: Researcher
}

export const contributionTargets: Record<Category, number> = {
  'Novelty Improvements': 2,
  'Literature Review Improvements': 2,
  'Major Problems': 5,
  'Improvement Opportunities': 5,
  'New Scientific References': 5,
}

export const categoryFields: Record<Category, { key: string; label: string; required?: boolean }[]> = {
  'Novelty Improvements': [
    { key: 'description', label: 'Proposed novelty', required: true },
    { key: 'justification', label: 'Scientific justification' },
    { key: 'difference', label: 'Difference from previous research' },
    { key: 'evidence', label: 'Supporting evidence' },
    { key: 'feasibility', label: 'Feasibility with existing data' },
    { key: 'analyses', label: 'Additional analyses required' },
    { key: 'section', label: 'Relevant manuscript section' },
  ],
  'Literature Review Improvements': [
    { key: 'description', label: 'Description', required: true },
    { key: 'studies', label: 'Relevant previous studies' },
    { key: 'gap', label: 'Research gap' },
    { key: 'section', label: 'Suggested manuscript section' },
    { key: 'positioning', label: 'Improved scientific positioning' },
  ],
  'Major Problems': [
    { key: 'description', label: 'Detailed explanation', required: true },
    { key: 'location', label: 'Exact section / page / paragraph' },
    { key: 'problem_type', label: 'Problem type' },
    { key: 'severity', label: 'Severity' },
    { key: 'why', label: 'Why this problem matters' },
    { key: 'solution', label: 'Suggested solution' },
  ],
  'Improvement Opportunities': [
    { key: 'description', label: 'Detailed proposal', required: true },
    { key: 'value', label: 'Scientific value' },
    { key: 'modifications', label: 'Required modifications' },
    { key: 'existing_data', label: 'Can existing data be used?' },
    { key: 'impact', label: 'Expected impact on manuscript quality' },
    { key: 'section', label: 'Relevant manuscript section' },
  ],
  'New Scientific References': [
    { key: 'authors', label: 'Authors' },
    { key: 'year', label: 'Publication year' },
    { key: 'journal', label: 'Journal' },
    { key: 'doi', label: 'DOI' },
    { key: 'url', label: 'Verified publication URL' },
    { key: 'findings', label: 'Main findings' },
    { key: 'relevance', label: 'Relevance to this manuscript' },
    { key: 'section', label: 'Exact section to cite in' },
    { key: 'claim', label: 'Specific claim or argument supported' },
    { key: 'verification', label: 'Verification status' },
  ],
}

export function titleFor(category: Category, fields: Record<string, string>) {
  if (category === 'Literature Review Improvements') return fields.topic || ''
  if (category === 'Major Problems') return fields.problem_title || ''
  if (category === 'Improvement Opportunities') return fields.improvement_title || ''
  if (category === 'New Scientific References') return fields.paper_title || ''
  return fields.proposal_title || ''
}

export function titleField(category: Category) {
  const titles: Record<Category, { key: string; label: string }> = {
    'Novelty Improvements': { key: 'proposal_title', label: 'Proposal title' },
    'Literature Review Improvements': { key: 'topic', label: 'Topic requiring improvement' },
    'Major Problems': { key: 'problem_title', label: 'Problem title' },
    'Improvement Opportunities': { key: 'improvement_title', label: 'Improvement title' },
    'New Scientific References': { key: 'paper_title', label: 'Full paper title' },
  }
  return titles[category]
}
