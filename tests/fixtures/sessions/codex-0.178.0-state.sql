CREATE TABLE threads (
    id TEXT PRIMARY KEY, rollout_path TEXT NOT NULL, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
    source TEXT NOT NULL, model_provider TEXT NOT NULL, cwd TEXT NOT NULL, title TEXT NOT NULL,
    sandbox_policy TEXT NOT NULL, approval_mode TEXT NOT NULL, tokens_used INTEGER NOT NULL DEFAULT 0,
    has_user_event INTEGER NOT NULL DEFAULT 0, archived INTEGER NOT NULL DEFAULT 0, archived_at INTEGER,
    git_sha TEXT, git_branch TEXT, git_origin_url TEXT, cli_version TEXT NOT NULL DEFAULT '',
    first_user_message TEXT NOT NULL DEFAULT '', agent_nickname TEXT, agent_role TEXT,
    memory_mode TEXT NOT NULL DEFAULT 'enabled', model TEXT, reasoning_effort TEXT, agent_path TEXT,
    created_at_ms INTEGER, updated_at_ms INTEGER, thread_source TEXT, preview TEXT NOT NULL DEFAULT '',
    recency_at INTEGER NOT NULL DEFAULT 0, recency_at_ms INTEGER NOT NULL DEFAULT 0,
    history_mode TEXT NOT NULL DEFAULT 'legacy', name TEXT, is_pinned INTEGER NOT NULL DEFAULT 0,
    thread_section_id TEXT, section_position INTEGER, section_entered_at_ms INTEGER, project_id TEXT,
    originator TEXT, daybreak_enabled BOOLEAN, creator_user_id TEXT, creator_account_id TEXT,
    attached_thread_parent_id TEXT);
INSERT INTO threads (id, rollout_path, created_at, updated_at, source, model_provider, cwd, title, sandbox_policy, approval_mode, cli_version, first_user_message, history_mode, originator, thread_source) VALUES ('01a2f000-0000-7000-8000-000000000001', '@HOME@/sessions/2026/12/19/rollout-2026-12-19T10-00-00-01a2f000-0000-7000-8000-000000000001.jsonl', 1797670800, 1797671400, 'vscode', 'openai', '/Users/x/vega', 'Vega invoices', 'read-only', 'on-request', '0.178.0', 'Vega invoices in PDF', 'paginated', 'codex_work_desktop', 'user');
INSERT INTO threads (id, rollout_path, created_at, updated_at, source, model_provider, cwd, title, sandbox_policy, approval_mode, cli_version, first_user_message, history_mode, originator, thread_source) VALUES ('01a2f000-0000-7000-8000-000000000002', '@HOME@/sessions/2026/12/18/rollout-2026-12-18T10-00-00-01a2f000-0000-7000-8000-000000000002.jsonl', 1797584400, 1797585000, 'cli', 'openai', '/Users/x/vega', '', 'read-only', 'on-request', '0.178.0', 'Plan the Lyra newsletter', 'legacy', 'codex_cli_rs', 'user');
INSERT INTO threads (id, rollout_path, created_at, updated_at, source, model_provider, cwd, title, sandbox_policy, approval_mode, cli_version, first_user_message, history_mode, originator, thread_source) VALUES ('01a2f000-0000-7000-8000-000000000003', '@HOME@/sessions/2026/12/19/rollout-x-01a2f000-0000-7000-8000-000000000003.jsonl', 1797670900, 1797671500, '{"subagent":{"other":"guardian"}}', 'openai', '/Users/x/vega', 'Review', 'read-only', 'on-request', '0.178.0', 'subagent-thread-text', 'paginated', 'codex_work_desktop', 'guardian_review');
INSERT INTO threads (id, rollout_path, created_at, updated_at, source, model_provider, cwd, title, sandbox_policy, approval_mode, cli_version, first_user_message, history_mode, originator, thread_source) VALUES ('01a2f000-0000-7000-8000-000000000004', '@HOME@/sessions/2026/12/17/rollout-2026-12-17T10-00-00-01a2f000-0000-7000-8000-000000000004.jsonl.zst', 1797498000, 1797498600, 'cli', 'openai', '/Users/x/vega', 'Atlas onboarding checklist', 'read-only', 'on-request', '0.178.0', 'Atlas onboarding', 'paginated', 'codex_cli_rs', 'user');
