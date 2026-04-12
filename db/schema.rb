# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_04_11_194500) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "accounts", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.text "onboarding_notes"
    t.string "slug", null: false
    t.string "status", default: "active", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_accounts_on_slug", unique: true
  end

  create_table "action_link_access_logs", force: :cascade do |t|
    t.datetime "accessed_at", null: false
    t.bigint "action_link_id", null: false
    t.datetime "created_at", null: false
    t.string "ip_address"
    t.string "outcome", null: false
    t.string "request_kind", null: false
    t.datetime "updated_at", null: false
    t.text "user_agent"
    t.index ["action_link_id", "ip_address", "accessed_at"], name: "index_action_link_access_logs_on_link_ip_and_accessed_at"
    t.index ["action_link_id"], name: "index_action_link_access_logs_on_action_link_id"
  end

  create_table "action_links", force: :cascade do |t|
    t.integer "access_count", default: 0, null: false
    t.string "action_type", null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.string "delivery_token", null: false
    t.datetime "expires_at"
    t.datetime "last_accessed_at"
    t.datetime "last_sent_at"
    t.string "lookup_token_digest", null: false
    t.datetime "revoked_at"
    t.bigint "revoked_by_id"
    t.string "sent_to"
    t.boolean "single_use", default: true, null: false
    t.string "status", default: "pending", null: false
    t.bigint "subject_id"
    t.string "subject_type"
    t.datetime "updated_at", null: false
    t.datetime "viewed_at"
    t.string "viewed_by_ip"
    t.text "viewed_user_agent"
    t.bigint "workspace_id", null: false
    t.index ["lookup_token_digest"], name: "index_action_links_on_lookup_token_digest", unique: true
    t.index ["revoked_by_id"], name: "index_action_links_on_revoked_by_id"
    t.index ["status"], name: "index_action_links_on_status"
    t.index ["subject_type", "subject_id"], name: "index_action_links_on_subject"
    t.index ["workspace_id"], name: "index_action_links_on_workspace_id"
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "ai_provider_credentials", force: :cascade do |t|
    t.text "api_key_ciphertext"
    t.string "api_key_last4"
    t.datetime "created_at", null: false
    t.string "local_endpoint"
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["workspace_id"], name: "index_ai_provider_credentials_on_workspace_id", unique: true
  end

  create_table "ai_runs", force: :cascade do |t|
    t.bigint "actor_id"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.text "error_message"
    t.string "input_fingerprint"
    t.jsonb "metadata_jsonb", default: {}, null: false
    t.jsonb "output_jsonb", default: {}, null: false
    t.string "prompt_version"
    t.string "provider_key", default: "fake", null: false
    t.string "provider_model"
    t.string "redaction_policy", default: "redacted", null: false
    t.string "run_type", default: "triage", null: false
    t.bigint "source_id"
    t.string "source_type"
    t.datetime "started_at"
    t.string "status", default: "pending", null: false
    t.string "trigger_mode", default: "manual", null: false
    t.datetime "updated_at", null: false
    t.jsonb "usage_jsonb", default: {}, null: false
    t.bigint "workspace_id", null: false
    t.index ["actor_id"], name: "index_ai_runs_on_actor_id"
    t.index ["source_type", "source_id"], name: "index_ai_runs_on_source"
    t.index ["workspace_id", "run_type", "created_at"], name: "index_ai_runs_on_workspace_id_and_run_type_and_created_at"
    t.index ["workspace_id", "status", "created_at"], name: "index_ai_runs_on_workspace_id_and_status_and_created_at"
    t.index ["workspace_id"], name: "index_ai_runs_on_workspace_id"
  end

  create_table "ai_suggestions", force: :cascade do |t|
    t.bigint "ai_run_id", null: false
    t.bigint "applied_record_id"
    t.string "applied_record_type"
    t.decimal "confidence", precision: 4, scale: 3, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.string "dedupe_key", null: false
    t.jsonb "proposed_payload_jsonb", default: {}, null: false
    t.datetime "reviewed_at"
    t.bigint "reviewer_id"
    t.string "status", default: "pending", null: false
    t.bigint "subject_id"
    t.string "subject_type"
    t.string "suggestion_type", null: false
    t.text "summary"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["ai_run_id"], name: "index_ai_suggestions_on_ai_run_id"
    t.index ["applied_record_type", "applied_record_id"], name: "index_ai_suggestions_on_applied_record"
    t.index ["reviewer_id"], name: "index_ai_suggestions_on_reviewer_id"
    t.index ["subject_type", "subject_id"], name: "index_ai_suggestions_on_subject"
    t.index ["workspace_id", "dedupe_key", "status"], name: "index_ai_suggestions_on_workspace_dedupe_status", unique: true
    t.index ["workspace_id", "status", "created_at"], name: "index_ai_suggestions_on_workspace_id_and_status_and_created_at"
    t.index ["workspace_id"], name: "index_ai_suggestions_on_workspace_id"
  end

  create_table "appointments", force: :cascade do |t|
    t.bigint "assigned_user_id"
    t.datetime "confirmation_sent_at"
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.bigint "customer_id", null: false
    t.datetime "ends_at"
    t.bigint "job_id", null: false
    t.string "location"
    t.datetime "no_show_logged_at"
    t.text "notes"
    t.datetime "starts_at", null: false
    t.string "status", default: "scheduled", null: false
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["assigned_user_id"], name: "index_appointments_on_assigned_user_id"
    t.index ["customer_id"], name: "index_appointments_on_customer_id"
    t.index ["job_id"], name: "index_appointments_on_job_id"
    t.index ["workspace_id", "starts_at"], name: "index_appointments_on_workspace_id_and_starts_at"
    t.index ["workspace_id"], name: "index_appointments_on_workspace_id"
  end

  create_table "attachments", force: :cascade do |t|
    t.bigint "attachable_id"
    t.string "attachable_type"
    t.string "attachment_kind"
    t.bigint "byte_size", default: 0, null: false
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "file_key"
    t.string "title"
    t.datetime "updated_at", null: false
    t.datetime "uploaded_at"
    t.bigint "workspace_id", null: false
    t.index ["attachable_type", "attachable_id"], name: "index_attachments_on_attachable"
    t.index ["workspace_id"], name: "index_attachments_on_workspace_id"
  end

  create_table "audit_entries", force: :cascade do |t|
    t.string "action", null: false
    t.bigint "auditable_id", null: false
    t.string "auditable_type", null: false
    t.jsonb "changes_jsonb", default: {}, null: false
    t.datetime "created_at", null: false
    t.string "reason"
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.bigint "workspace_id", null: false
    t.index ["auditable_type", "auditable_id"], name: "index_audit_entries_on_auditable"
    t.index ["user_id"], name: "index_audit_entries_on_user_id"
    t.index ["workspace_id"], name: "index_audit_entries_on_workspace_id"
  end

  create_table "cases", force: :cascade do |t|
    t.bigint "appointment_id"
    t.bigint "assignee_id"
    t.string "case_type", default: "general", null: false
    t.datetime "closed_at"
    t.datetime "created_at", null: false
    t.bigint "customer_id"
    t.datetime "due_at"
    t.jsonb "evidence_requirements_jsonb", default: [], null: false
    t.bigint "invoice_id"
    t.bigint "job_id"
    t.datetime "opened_at"
    t.bigint "opened_by_id"
    t.string "outcome", default: "pending", null: false
    t.string "priority", default: "normal", null: false
    t.string "status", default: "open", null: false
    t.text "summary"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["appointment_id"], name: "index_cases_on_appointment_id"
    t.index ["assignee_id"], name: "index_cases_on_assignee_id"
    t.index ["customer_id"], name: "index_cases_on_customer_id"
    t.index ["invoice_id"], name: "index_cases_on_invoice_id"
    t.index ["job_id"], name: "index_cases_on_job_id"
    t.index ["opened_by_id"], name: "index_cases_on_opened_by_id"
    t.index ["workspace_id"], name: "index_cases_on_workspace_id"
  end

  create_table "customers", force: :cascade do |t|
    t.string "company_name"
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.string "email"
    t.string "name", null: false
    t.text "notes"
    t.string "phone"
    t.string "status", default: "active", null: false
    t.string "time_zone"
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["created_by_id"], name: "index_customers_on_created_by_id"
    t.index ["workspace_id", "status"], name: "index_customers_on_workspace_id_and_status"
    t.index ["workspace_id"], name: "index_customers_on_workspace_id"
  end

  create_table "events", force: :cascade do |t|
    t.bigint "actor_id"
    t.string "actor_type"
    t.string "channel", default: "system", null: false
    t.datetime "created_at", null: false
    t.string "event_type", null: false
    t.string "immutable_hash", null: false
    t.jsonb "metadata_jsonb", default: {}, null: false
    t.datetime "occurred_at", null: false
    t.jsonb "payload_jsonb", default: {}, null: false
    t.integer "payload_version", default: 1, null: false
    t.bigint "subject_id"
    t.string "subject_type"
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["actor_type", "actor_id"], name: "index_events_on_actor"
    t.index ["subject_type", "subject_id"], name: "index_events_on_subject"
    t.index ["workspace_id", "event_type"], name: "index_events_on_workspace_id_and_event_type"
    t.index ["workspace_id", "occurred_at"], name: "index_events_on_workspace_id_and_occurred_at"
    t.index ["workspace_id"], name: "index_events_on_workspace_id"
  end

  create_table "integrations", force: :cascade do |t|
    t.datetime "connected_at"
    t.datetime "created_at", null: false
    t.datetime "last_synced_at"
    t.string "provider", null: false
    t.jsonb "settings_jsonb", default: {}, null: false
    t.string "status", default: "disconnected", null: false
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["workspace_id", "provider"], name: "index_integrations_on_workspace_id_and_provider", unique: true
    t.index ["workspace_id"], name: "index_integrations_on_workspace_id"
  end

  create_table "invoice_profiles", force: :cascade do |t|
    t.text "company_address"
    t.string "company_email"
    t.string "company_name"
    t.string "company_phone"
    t.datetime "created_at", null: false
    t.text "default_message"
    t.text "default_terms"
    t.jsonb "field_definitions_jsonb", default: [], null: false
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["workspace_id"], name: "index_invoice_profiles_on_workspace_id", unique: true
  end

  create_table "invoices", force: :cascade do |t|
    t.bigint "balance_cents", default: 0, null: false
    t.datetime "created_at", null: false
    t.jsonb "custom_fields_jsonb", default: [], null: false
    t.bigint "customer_id", null: false
    t.date "due_on"
    t.datetime "issued_at"
    t.bigint "job_id"
    t.text "notes"
    t.string "number", null: false
    t.datetime "paid_at"
    t.jsonb "policy_snapshot_jsonb", default: [], null: false
    t.string "status", default: "draft", null: false
    t.string "summary"
    t.bigint "total_cents", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["customer_id"], name: "index_invoices_on_customer_id"
    t.index ["job_id"], name: "index_invoices_on_job_id"
    t.index ["workspace_id", "number"], name: "index_invoices_on_workspace_id_and_number", unique: true
    t.index ["workspace_id"], name: "index_invoices_on_workspace_id"
  end

  create_table "jobs", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "currency", default: "USD", null: false
    t.bigint "customer_id", null: false
    t.bigint "deposit_amount_cents", default: 0, null: false
    t.date "ends_on"
    t.bigint "owner_id"
    t.string "reference_number"
    t.text "scope_summary"
    t.date "starts_on"
    t.string "status", default: "draft", null: false
    t.bigint "subtotal_cents", default: 0, null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["customer_id"], name: "index_jobs_on_customer_id"
    t.index ["owner_id"], name: "index_jobs_on_owner_id"
    t.index ["workspace_id", "reference_number"], name: "index_jobs_on_workspace_id_and_reference_number", unique: true
    t.index ["workspace_id"], name: "index_jobs_on_workspace_id"
  end

  create_table "memberships", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "invited_at"
    t.datetime "last_active_at"
    t.bigint "role_id", null: false
    t.string "status", default: "active", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.bigint "workspace_id", null: false
    t.index ["account_id"], name: "index_memberships_on_account_id"
    t.index ["role_id"], name: "index_memberships_on_role_id"
    t.index ["user_id", "workspace_id"], name: "index_memberships_on_user_id_and_workspace_id", unique: true
    t.index ["user_id"], name: "index_memberships_on_user_id"
    t.index ["workspace_id"], name: "index_memberships_on_workspace_id"
  end

  create_table "messages", force: :cascade do |t|
    t.bigint "action_link_id"
    t.text "body"
    t.string "channel", default: "email", null: false
    t.datetime "created_at", null: false
    t.bigint "customer_id"
    t.datetime "delivered_at"
    t.string "direction", default: "outbound", null: false
    t.string "external_id"
    t.bigint "job_id"
    t.datetime "sent_at"
    t.string "status", default: "draft", null: false
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["action_link_id"], name: "index_messages_on_action_link_id"
    t.index ["customer_id"], name: "index_messages_on_customer_id"
    t.index ["job_id"], name: "index_messages_on_job_id"
    t.index ["workspace_id"], name: "index_messages_on_workspace_id"
  end

  create_table "payment_attempts", force: :cascade do |t|
    t.datetime "attempted_at"
    t.datetime "created_at", null: false
    t.string "failure_code"
    t.text "failure_message"
    t.bigint "invoice_id"
    t.bigint "payment_id"
    t.string "provider_reference"
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["invoice_id"], name: "index_payment_attempts_on_invoice_id"
    t.index ["payment_id"], name: "index_payment_attempts_on_payment_id"
    t.index ["workspace_id"], name: "index_payment_attempts_on_workspace_id"
  end

  create_table "payments", force: :cascade do |t|
    t.bigint "amount_cents", default: 0, null: false
    t.datetime "created_at", null: false
    t.text "failure_reason"
    t.bigint "invoice_id"
    t.datetime "paid_at"
    t.string "provider"
    t.string "provider_payment_id"
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["invoice_id"], name: "index_payments_on_invoice_id"
    t.index ["workspace_id", "provider_payment_id"], name: "index_payments_on_workspace_id_and_provider_payment_id"
    t.index ["workspace_id"], name: "index_payments_on_workspace_id"
  end

  create_table "policy_acknowledgments", force: :cascade do |t|
    t.datetime "acknowledged_at"
    t.bigint "action_link_id"
    t.bigint "appointment_id"
    t.datetime "created_at", null: false
    t.bigint "customer_id", null: false
    t.string "ip_address"
    t.jsonb "policy_snapshot_jsonb", default: {}, null: false
    t.bigint "policy_template_id", null: false
    t.string "signer_email"
    t.string "signer_name"
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.bigint "workspace_id", null: false
    t.index ["action_link_id"], name: "index_policy_acknowledgments_on_action_link_id"
    t.index ["appointment_id"], name: "index_policy_acknowledgments_on_appointment_id"
    t.index ["customer_id"], name: "index_policy_acknowledgments_on_customer_id"
    t.index ["policy_template_id"], name: "index_policy_acknowledgments_on_policy_template_id"
    t.index ["workspace_id"], name: "index_policy_acknowledgments_on_workspace_id"
  end

  create_table "policy_templates", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.text "body", null: false
    t.string "category", default: "deposit", null: false
    t.string "content_mode", default: "form", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.integer "version", default: 1, null: false
    t.bigint "workspace_id", null: false
    t.index ["workspace_id", "content_mode"], name: "index_policy_templates_on_workspace_id_and_content_mode"
    t.index ["workspace_id"], name: "index_policy_templates_on_workspace_id"
  end

  create_table "recovery_sequences", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "last_step_at"
    t.jsonb "metadata_jsonb", default: {}, null: false
    t.string "sequence_type", null: false
    t.datetime "started_at"
    t.string "status", default: "draft", null: false
    t.datetime "stopped_at"
    t.bigint "subject_id"
    t.string "subject_type"
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["subject_type", "subject_id"], name: "index_recovery_sequences_on_subject"
    t.index ["workspace_id"], name: "index_recovery_sequences_on_workspace_id"
  end

  create_table "roles", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.string "key", null: false
    t.string "name", null: false
    t.jsonb "permissions_jsonb", default: {}, null: false
    t.boolean "system", default: false, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "key"], name: "index_roles_on_account_id_and_key", unique: true
    t.index ["account_id"], name: "index_roles_on_account_id"
  end

  create_table "tasks", force: :cascade do |t|
    t.bigint "ai_suggestion_id"
    t.bigint "assignee_id"
    t.bigint "case_id"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.text "description"
    t.date "due_on"
    t.jsonb "metadata_jsonb", default: {}, null: false
    t.string "priority", default: "normal", null: false
    t.string "source", default: "manual", null: false
    t.string "status", default: "open", null: false
    t.bigint "subject_id"
    t.string "subject_type"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["ai_suggestion_id"], name: "index_tasks_on_ai_suggestion_id"
    t.index ["assignee_id"], name: "index_tasks_on_assignee_id"
    t.index ["case_id"], name: "index_tasks_on_case_id"
    t.index ["created_by_id"], name: "index_tasks_on_created_by_id"
    t.index ["subject_type", "subject_id"], name: "index_tasks_on_subject"
    t.index ["workspace_id", "status", "due_on"], name: "index_tasks_on_workspace_id_and_status_and_due_on"
    t.index ["workspace_id"], name: "index_tasks_on_workspace_id"
  end

  create_table "testimonial_requests", force: :cascade do |t|
    t.bigint "appointment_id"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.bigint "customer_id", null: false
    t.string "delivery_channel", default: "email", null: false
    t.datetime "expires_at"
    t.bigint "job_id"
    t.datetime "requested_at"
    t.string "status", default: "pending", null: false
    t.string "token", null: false
    t.datetime "updated_at", null: false
    t.bigint "workspace_id", null: false
    t.index ["appointment_id"], name: "index_testimonial_requests_on_appointment_id"
    t.index ["customer_id"], name: "index_testimonial_requests_on_customer_id"
    t.index ["job_id"], name: "index_testimonial_requests_on_job_id"
    t.index ["token"], name: "index_testimonial_requests_on_token", unique: true
    t.index ["workspace_id"], name: "index_testimonial_requests_on_workspace_id"
  end

  create_table "testimonials", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "customer_id", null: false
    t.string "media_type", default: "text", null: false
    t.string "permission_status", default: "pending", null: false
    t.text "quote_text"
    t.string "status", default: "submitted", null: false
    t.datetime "submitted_at"
    t.string "tag_list"
    t.bigint "testimonial_request_id"
    t.datetime "updated_at", null: false
    t.string "video_url"
    t.bigint "workspace_id", null: false
    t.index ["customer_id"], name: "index_testimonials_on_customer_id"
    t.index ["testimonial_request_id"], name: "index_testimonials_on_testimonial_request_id"
    t.index ["workspace_id"], name: "index_testimonials_on_workspace_id"
  end

  create_table "user_sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "ip_address"
    t.datetime "last_seen_at", null: false
    t.datetime "mfa_verified_at"
    t.datetime "revoked_at"
    t.bigint "revoked_by_id"
    t.string "session_token_digest", null: false
    t.datetime "signed_in_at", null: false
    t.datetime "signed_out_at"
    t.datetime "updated_at", null: false
    t.text "user_agent"
    t.bigint "user_id", null: false
    t.index ["revoked_by_id"], name: "index_user_sessions_on_revoked_by_id"
    t.index ["session_token_digest"], name: "index_user_sessions_on_session_token_digest", unique: true
    t.index ["user_id", "last_seen_at"], name: "index_user_sessions_on_user_id_and_last_seen_at"
    t.index ["user_id"], name: "index_user_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "first_name"
    t.string "last_name"
    t.string "mfa_code_digest"
    t.datetime "mfa_code_expires_at"
    t.datetime "mfa_code_sent_at"
    t.string "mfa_delivery_method", default: "email", null: false
    t.datetime "mfa_enabled_at"
    t.integer "privileged_failed_attempts", default: 0, null: false
    t.datetime "privileged_locked_until_at"
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.integer "system_role", default: 0, null: false
    t.string "time_zone"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "webhook_deliveries", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "event_type"
    t.string "external_id"
    t.text "failure_reason"
    t.string "idempotency_key"
    t.bigint "integration_id"
    t.jsonb "payload_jsonb", default: {}, null: false
    t.datetime "processed_at"
    t.string "provider", null: false
    t.boolean "signature_valid", default: false, null: false
    t.string "status", default: "received", null: false
    t.datetime "updated_at", null: false
    t.bigint "workspace_id"
    t.index ["integration_id"], name: "index_webhook_deliveries_on_integration_id"
    t.index ["provider", "idempotency_key"], name: "index_webhook_deliveries_on_provider_and_idempotency_key", unique: true
    t.index ["workspace_id"], name: "index_webhook_deliveries_on_workspace_id"
  end

  create_table "workspaces", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.jsonb "settings", default: {}, null: false
    t.string "slug", null: false
    t.string "status", default: "active", null: false
    t.string "time_zone", default: "Central Time (US & Canada)", null: false
    t.datetime "updated_at", null: false
    t.string "vertical"
    t.index ["account_id", "slug"], name: "index_workspaces_on_account_id_and_slug", unique: true
    t.index ["account_id"], name: "index_workspaces_on_account_id"
  end

  add_foreign_key "action_link_access_logs", "action_links"
  add_foreign_key "action_links", "users", column: "revoked_by_id"
  add_foreign_key "action_links", "workspaces"
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "ai_provider_credentials", "workspaces"
  add_foreign_key "ai_runs", "users", column: "actor_id"
  add_foreign_key "ai_runs", "workspaces"
  add_foreign_key "ai_suggestions", "ai_runs"
  add_foreign_key "ai_suggestions", "users", column: "reviewer_id"
  add_foreign_key "ai_suggestions", "workspaces"
  add_foreign_key "appointments", "customers"
  add_foreign_key "appointments", "jobs"
  add_foreign_key "appointments", "users", column: "assigned_user_id"
  add_foreign_key "appointments", "workspaces"
  add_foreign_key "attachments", "workspaces"
  add_foreign_key "audit_entries", "users"
  add_foreign_key "audit_entries", "workspaces"
  add_foreign_key "cases", "appointments"
  add_foreign_key "cases", "customers"
  add_foreign_key "cases", "invoices"
  add_foreign_key "cases", "jobs"
  add_foreign_key "cases", "users", column: "assignee_id"
  add_foreign_key "cases", "users", column: "opened_by_id"
  add_foreign_key "cases", "workspaces"
  add_foreign_key "customers", "users", column: "created_by_id"
  add_foreign_key "customers", "workspaces"
  add_foreign_key "events", "workspaces"
  add_foreign_key "integrations", "workspaces"
  add_foreign_key "invoice_profiles", "workspaces"
  add_foreign_key "invoices", "customers"
  add_foreign_key "invoices", "jobs"
  add_foreign_key "invoices", "workspaces"
  add_foreign_key "jobs", "customers"
  add_foreign_key "jobs", "users", column: "owner_id"
  add_foreign_key "jobs", "workspaces"
  add_foreign_key "memberships", "accounts"
  add_foreign_key "memberships", "roles"
  add_foreign_key "memberships", "users"
  add_foreign_key "memberships", "workspaces"
  add_foreign_key "messages", "action_links"
  add_foreign_key "messages", "customers"
  add_foreign_key "messages", "jobs"
  add_foreign_key "messages", "workspaces"
  add_foreign_key "payment_attempts", "invoices"
  add_foreign_key "payment_attempts", "payments"
  add_foreign_key "payment_attempts", "workspaces"
  add_foreign_key "payments", "invoices"
  add_foreign_key "payments", "workspaces"
  add_foreign_key "policy_acknowledgments", "action_links"
  add_foreign_key "policy_acknowledgments", "appointments"
  add_foreign_key "policy_acknowledgments", "customers"
  add_foreign_key "policy_acknowledgments", "policy_templates"
  add_foreign_key "policy_acknowledgments", "workspaces"
  add_foreign_key "policy_templates", "workspaces"
  add_foreign_key "recovery_sequences", "workspaces"
  add_foreign_key "roles", "accounts"
  add_foreign_key "tasks", "ai_suggestions"
  add_foreign_key "tasks", "cases"
  add_foreign_key "tasks", "users", column: "assignee_id"
  add_foreign_key "tasks", "users", column: "created_by_id"
  add_foreign_key "tasks", "workspaces"
  add_foreign_key "testimonial_requests", "appointments"
  add_foreign_key "testimonial_requests", "customers"
  add_foreign_key "testimonial_requests", "jobs"
  add_foreign_key "testimonial_requests", "workspaces"
  add_foreign_key "testimonials", "customers"
  add_foreign_key "testimonials", "testimonial_requests"
  add_foreign_key "testimonials", "workspaces"
  add_foreign_key "user_sessions", "users"
  add_foreign_key "user_sessions", "users", column: "revoked_by_id"
  add_foreign_key "webhook_deliveries", "integrations"
  add_foreign_key "webhook_deliveries", "workspaces"
  add_foreign_key "workspaces", "accounts"
end
