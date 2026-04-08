module DossierSeeds
  module Data
    module Catalog
      extend self

      SEED_RANDOM = 424_242
      DEFAULT_PASSWORD = ENV.fetch("DOSSIER_DEMO_PASSWORD", "password123!")
      DEFAULT_TIME_ZONE = "Central Time (US & Canada)"
      RESET_EMAIL = "reset@northstar-detail.com"
      FULL_PERMISSIONS = {
        "customers" => true,
        "jobs" => true,
        "appointments" => true,
        "invoices" => true,
        "recovery" => true,
        "cases" => true,
        "testimonials" => true,
        "policies" => true,
        "integrations" => true,
        "evidence_packets" => true
      }.freeze

      ROLE_TEMPLATES = {
        owner: {
          key: "owner",
          name: "Owner",
          system: true,
          permissions_jsonb: { all: true }
        },
        admin: {
          key: "admin",
          name: "Admin",
          system: true,
          permissions_jsonb: FULL_PERMISSIONS
        },
        manager: {
          key: "manager",
          name: "Manager",
          system: true,
          permissions_jsonb: FULL_PERMISSIONS.except("integrations")
        },
        operator: {
          key: "operator",
          name: "Staff",
          system: true,
          permissions_jsonb: {
            customers: true,
            jobs: true,
            appointments: true
          }
        },
        viewer: {
          key: "viewer",
          name: "Viewer",
          system: true,
          permissions_jsonb: {
            customers: true,
            appointments: true,
            evidence_packets: true
          }
        }
      }.freeze

      SCENARIO_CYCLE = [
        :healthy_repeat_client_journey,
        :paid_invoice_then_testimonial_request_then_completed_testimonial,
        :new_lead_to_booked_to_paid,
        :overdue_invoice_with_follow_up_activity,
        :paid_invoice_then_testimonial_request_then_completed_testimonial,
        :cancelled_appointment_and_reschedule_flow,
        :dispute_or_incident_case_with_evidence_timeline,
        :signed_policy_then_no_show_with_retained_deposit,
        :healthy_repeat_client_journey
      ].freeze

      FIRST_NAMES = %w[
        Maya Jordan Avery Nia Elena Rowan June Mateo Harper Sonia Lena Theo
        Camille Darius Priya Omar Leila Mason Quinn Riley Sienna Carter
        Julian Nova Micah Selena Talia Adrian Nadia Ezra Bianca Marcus
        Isabel Remy Tessa Finley Gia Kendall Milo Naomi Piper Wren
      ].freeze
      LAST_NAMES = %w[
        Torres Bennett Brooks Ruiz Kim Patel Alvarez Lane Morales Fields
        Monroe Carter Simmons Hale Vega Lawson Bishop Grant Foster Quinn
        Navarro Ellis Boone Mercer Flynn Hayes Rivers Sloan Moreno Abbott
        Holloway Sinclair Vaughn Barrett Hudson Knight Perry Dixon
      ].freeze
      COMPANY_PREFIXES = %w[
        Harbor North River Oak Lake Summit Bright Elm Cedar Mason Willow
        Atlas Meridian Maple Copper Juniper Crest Lineage Alder Signal
      ].freeze
      COMPANY_SUFFIXES = %w[
        Dental Group Realty Studio Collective Advisors Partners Interiors
        Medspa Logistics Design Lab Wellness Co Holdings Consulting Supply
      ].freeze

      ORGANIZATIONS = [
        {
          key: :northstar_detail,
          profile: :larger_demo_org,
          name: "Northstar Detail Co.",
          account_slug: "northstar-detail",
          account_status: "active",
          workspace_name: "Northstar Detail HQ",
          workspace_slug: "northstar-detail-hq",
          workspace_status: "active",
          vertical: "auto_detailer",
          business_type: "auto detailer",
          city: "Chicago",
          state: "IL",
          time_zone: "Central Time (US & Canada)",
          calendar_offset: 1,
          business_days: [ 1, 2, 3, 4, 5, 6 ],
          hour_slots: [ 8, 9, 10, 11, 13, 14, 15, 16 ],
          email_domain: "northstar-detail.com",
          phone_area_code: "312",
          client_count: 28,
          lead_count: 3,
          archived_count: 2,
          invoice_fields: [ "Vehicle", "Service bay", "Advisor" ],
          service_names: [
            "Full interior reset",
            "Ceramic coating refresh",
            "Paint correction package",
            "Fleet wash and photo proof",
            "Concierge pickup detail"
          ],
          price_points_cents: [ 18_000, 28_000, 42_000, 65_000, 95_000 ],
          address: "401 W Huron St\nChicago, IL 60654",
          default_message: "Northstar logs every approval, payment, and service milestone so the team can resolve issues without guesswork.",
          default_terms: "Deposits reserve the detail bay. Service changes, no-shows, and refunds follow the signed policy record attached to each job.",
          named_team: [
            { email: "admin@northstar-detail.com", first_name: "Avery", last_name: "North", role: :owner, label: "Busy org owner", mfa_enabled: true },
            { email: "manager@northstar-detail.com", first_name: "Morgan", last_name: "Vale", role: :manager, label: "Manager demo" },
            { email: "staff@northstar-detail.com", first_name: "Jules", last_name: "Carter", role: :operator, label: "Staff demo" },
            { email: "readonly@northstar-detail.com", first_name: "Reese", last_name: "Monroe", role: :viewer, label: "Limited-scope viewer demo" },
            { email: "invitee@northstar-detail.com", first_name: "Indie", last_name: "Brooks", role: :operator, status: "invited", invited_at_days_ago: 4, label: "Invite flow demo" },
            { email: "disabled@northstar-detail.com", first_name: "Lane", last_name: "Foster", role: :operator, status: "suspended", label: "Suspended access demo" },
            { email: RESET_EMAIL, first_name: "Taylor", last_name: "Quinn", role: :operator, label: "Password reset demo" }
          ],
          generated_team_counts: { admin: 1, manager: 2, operator: 4 },
          anchors: [
            { email_local: "maya.torres", name: "Maya Torres", company_name: "Lakefront Dental Group", scenario: :paid_invoice_then_testimonial_request_then_completed_testimonial },
            { email_local: "omar.fields", name: "Omar Fields", company_name: "Skyline Realty Advisors", scenario: :healthy_repeat_client_journey },
            { email_local: "nia.brooks", name: "Nia Brooks", company_name: "Willow Event House", scenario: :signed_policy_then_no_show_with_retained_deposit },
            { email_local: "sonia.patel", name: "Sonia Patel", company_name: "Patel Medspa", scenario: :dispute_or_incident_case_with_evidence_timeline },
            { email_local: "jordan.bennett", name: "Jordan Bennett", company_name: "Bennett Legal Group", scenario: :overdue_invoice_with_follow_up_activity },
            { email_local: "harper.lane", name: "Harper Lane", company_name: "Harper Lane Homes", scenario: :cancelled_appointment_and_reschedule_flow }
          ]
        },
        {
          key: :meridian_ink,
          profile: :larger_demo_org,
          name: "Meridian Ink Collective",
          account_slug: "meridian-ink",
          account_status: "active",
          workspace_name: "Meridian Ink Studio",
          workspace_slug: "meridian-ink-studio",
          workspace_status: "active",
          vertical: "tattoo_or_piercing_shop",
          business_type: "tattoo and piercing studio",
          city: "Austin",
          state: "TX",
          time_zone: "Central Time (US & Canada)",
          calendar_offset: 2,
          business_days: [ 2, 3, 4, 5, 6, 0 ],
          hour_slots: [ 11, 12, 13, 14, 15, 16, 18 ],
          email_domain: "meridian-ink.com",
          phone_area_code: "512",
          client_count: 24,
          lead_count: 2,
          archived_count: 2,
          invoice_fields: [ "Artist", "Session block", "Reference approval" ],
          service_names: [
            "Blackwork sleeve session",
            "Fine line consultation",
            "Color refresh appointment",
            "Piercing aftercare follow-up",
            "Flash day reservation"
          ],
          price_points_cents: [ 12_000, 18_000, 26_000, 38_000, 52_000 ],
          address: "1812 E 6th St\nAustin, TX 78702",
          default_message: "Meridian keeps signed releases, deposits, and session notes in one place so artists can stay focused on client work.",
          default_terms: "Appointments, deposits, reschedules, and release approvals are governed by the signed policy set attached to each session.",
          named_team: [
            { email: "owner@meridian-ink.com", first_name: "Gia", last_name: "Mercer", role: :owner, mfa_enabled: true },
            { email: "admin@meridian-ink.com", first_name: "Theo", last_name: "Abbott", role: :admin },
            { email: "manager@meridian-ink.com", first_name: "Camille", last_name: "Sinclair", role: :manager },
            { email: "viewer@meridian-ink.com", first_name: "Selena", last_name: "Knight", role: :viewer }
          ],
          generated_team_counts: { manager: 1, operator: 4 },
          anchors: [
            { email_local: "leila.vega", name: "Leila Vega", company_name: "North Cedar Creative", scenario: :paid_invoice_then_testimonial_request_then_completed_testimonial },
            { email_local: "adrian.hudson", name: "Adrian Hudson", company_name: "Hudson Fitness", scenario: :overdue_invoice_with_follow_up_activity },
            { email_local: "naomi.perry", name: "Naomi Perry", company_name: "Perry Social Club", scenario: :dispute_or_incident_case_with_evidence_timeline }
          ]
        },
        {
          key: :hearthside_cleaning,
          profile: :small_team,
          name: "Hearthside Cleaning Co.",
          account_slug: "hearthside-cleaning",
          account_status: "trialing",
          workspace_name: "Hearthside Field Ops",
          workspace_slug: "hearthside-field-ops",
          workspace_status: "active",
          vertical: "cleaning_service",
          business_type: "cleaning service",
          city: "Minneapolis",
          state: "MN",
          time_zone: "Central Time (US & Canada)",
          calendar_offset: 3,
          business_days: [ 1, 2, 3, 4, 5 ],
          hour_slots: [ 7, 8, 9, 11, 13, 14, 15 ],
          email_domain: "hearthside-cleaning.com",
          phone_area_code: "612",
          client_count: 14,
          lead_count: 2,
          archived_count: 1,
          invoice_fields: [ "Property", "Crew lead", "Access code" ],
          service_names: [
            "Move-out clean",
            "Recurring office clean",
            "Post-renovation cleanup",
            "Deep clean reset"
          ],
          price_points_cents: [ 11_000, 16_500, 22_000, 31_000 ],
          address: "945 N 3rd St\nMinneapolis, MN 55401",
          default_message: "Hearthside uses Dossier for recurring access instructions, service proof, and billing follow-up.",
          default_terms: "Service windows, entry instructions, and late cancellation charges follow the signed workspace policies.",
          named_team: [
            { email: "owner@hearthside-cleaning.com", first_name: "Priya", last_name: "Lawson", role: :owner, mfa_enabled: true },
            { email: "manager@hearthside-cleaning.com", first_name: "Marcus", last_name: "Dixon", role: :manager }
          ],
          generated_team_counts: { admin: 1, operator: 3 },
          anchors: [
            { email_local: "bianca.rivers", name: "Bianca Rivers", company_name: "Oakline Dental", scenario: :healthy_repeat_client_journey }
          ]
        },
        {
          key: :elm_emery_esthetics,
          profile: :small_team,
          name: "Elm & Emery Esthetics",
          account_slug: "elm-emery-esthetics",
          account_status: "active",
          workspace_name: "Elm & Emery Studio",
          workspace_slug: "elm-emery-studio",
          workspace_status: "active",
          vertical: "esthetician_or_salon",
          business_type: "esthetician studio",
          city: "Atlanta",
          state: "GA",
          time_zone: "Eastern Time (US & Canada)",
          calendar_offset: 4,
          business_days: [ 1, 2, 3, 4, 5, 6 ],
          hour_slots: [ 9, 10, 11, 12, 14, 15, 16 ],
          email_domain: "elm-emery.com",
          phone_area_code: "404",
          client_count: 14,
          lead_count: 2,
          archived_count: 1,
          invoice_fields: [ "Provider", "Room", "Aftercare plan" ],
          service_names: [
            "Hydrafacial series",
            "Brow lamination session",
            "Chemical peel consult",
            "Skin reset package"
          ],
          price_points_cents: [ 14_000, 19_000, 24_000, 36_000 ],
          address: "1260 Howell Mill Rd NW\nAtlanta, GA 30318",
          default_message: "Elm & Emery tracks intake forms, policy signatures, and follow-up proof for every booked service.",
          default_terms: "Deposits, aftercare instructions, and late changes all reference the signed esthetics policy set in the job record.",
          named_team: [
            { email: "owner@elm-emery.com", first_name: "Lena", last_name: "Hayes", role: :owner, mfa_enabled: true },
            { email: "admin@elm-emery.com", first_name: "Remy", last_name: "Boone", role: :admin }
          ],
          generated_team_counts: { manager: 1, operator: 3 },
          anchors: []
        },
        {
          key: :brightline_handyman,
          profile: :small_team,
          name: "Brightline Handyman Services",
          account_slug: "brightline-handyman",
          account_status: "active",
          workspace_name: "Brightline Dispatch",
          workspace_slug: "brightline-dispatch",
          workspace_status: "active",
          vertical: "handyman_or_home_service",
          business_type: "handyman service",
          city: "Denver",
          state: "CO",
          time_zone: "Mountain Time (US & Canada)",
          calendar_offset: 5,
          business_days: [ 1, 2, 3, 4, 5 ],
          hour_slots: [ 8, 9, 10, 12, 13, 14, 15 ],
          email_domain: "brightline-handyman.com",
          phone_area_code: "303",
          client_count: 13,
          lead_count: 2,
          archived_count: 1,
          invoice_fields: [ "Property", "Tech", "Materials note" ],
          service_names: [
            "Drywall patch and paint",
            "Fixture swap visit",
            "Punch list walkthrough",
            "Rental turnover repair"
          ],
          price_points_cents: [ 15_000, 22_000, 34_000, 48_000 ],
          address: "2741 Walnut St\nDenver, CO 80205",
          default_message: "Brightline relies on timeline history and proof attachments for every service visit and billing decision.",
          default_terms: "Scope changes, missed access windows, and completion approvals all attach to the signed service policy set.",
          named_team: [
            { email: "owner@brightline-handyman.com", first_name: "Micah", last_name: "Hudson", role: :owner, mfa_enabled: true },
            { email: "suspended@brightline-handyman.com", first_name: "Nova", last_name: "Mercer", role: :operator, status: "suspended" }
          ],
          generated_team_counts: { admin: 1, manager: 1, operator: 3 },
          anchors: []
        },
        {
          key: :harborlight_photo,
          profile: :small_team,
          name: "Harborlight Photo Studio",
          account_slug: "harborlight-photo",
          account_status: "active",
          workspace_name: "Harborlight Bookings",
          workspace_slug: "harborlight-bookings",
          workspace_status: "active",
          vertical: "photographer",
          business_type: "photography studio",
          city: "Seattle",
          state: "WA",
          time_zone: "Pacific Time (US & Canada)",
          calendar_offset: 6,
          business_days: [ 2, 3, 4, 5, 6 ],
          hour_slots: [ 9, 10, 11, 13, 14, 15, 16 ],
          email_domain: "harborlight-photo.com",
          phone_area_code: "206",
          client_count: 12,
          lead_count: 1,
          archived_count: 1,
          invoice_fields: [ "Shoot type", "Location", "Producer" ],
          service_names: [
            "Editorial portrait session",
            "Brand story half-day",
            "Property photo refresh",
            "Launch campaign gallery"
          ],
          price_points_cents: [ 32_000, 55_000, 84_000, 125_000 ],
          address: "1411 4th Ave\nSeattle, WA 98101",
          default_message: "Harborlight uses Dossier for approvals, gallery delivery confirmation, and testimonial collection.",
          default_terms: "Booking deposits, delivery approvals, and reschedule requests all follow the signed production policies on file.",
          named_team: [
            { email: "owner@harborlight-photo.com", first_name: "Sienna", last_name: "Vaughn", role: :owner, mfa_enabled: true }
          ],
          generated_team_counts: { admin: 1, manager: 1, operator: 2 },
          anchors: []
        },
        {
          key: :solo_canvas_coaching,
          profile: :solo_operator,
          name: "Solo Canvas Coaching",
          account_slug: "solo-canvas-coaching",
          account_status: "trialing",
          workspace_name: "Solo Canvas Practice",
          workspace_slug: "solo-canvas-practice",
          workspace_status: "active",
          vertical: "consultant_or_coach",
          business_type: "consulting and coaching",
          city: "Dallas",
          state: "TX",
          time_zone: "Central Time (US & Canada)",
          calendar_offset: 7,
          business_days: [ 1, 2, 3, 4, 5 ],
          hour_slots: [ 9, 10, 11, 13, 14, 15 ],
          email_domain: "solo-canvas.co",
          phone_area_code: "214",
          client_count: 10,
          lead_count: 2,
          archived_count: 1,
          invoice_fields: [ "Program", "Session window", "Coordinator" ],
          service_names: [
            "Mindset intensive",
            "Quarterly planning session",
            "Accountability sprint",
            "Workshop follow-up"
          ],
          price_points_cents: [ 18_000, 28_000, 44_000, 72_000 ],
          address: "1900 Pacific Ave\nDallas, TX 75201",
          default_message: "Solo Canvas keeps coaching notes, approvals, and payment follow-up inside a lightweight but credible demo workspace.",
          default_terms: "Sessions, cancellations, and refunds follow the signed service policies attached to each client plan.",
          named_team: [
            { email: "owner@solo-canvas.co", first_name: "Talia", last_name: "Grant", role: :owner, mfa_enabled: true }
          ],
          generated_team_counts: { operator: 1 },
          anchors: []
        },
        {
          key: :oakroot_barber,
          profile: :solo_operator,
          name: "Oakroot Barber Studio",
          account_slug: "oakroot-barber",
          account_status: "active",
          workspace_name: "Oakroot Chair Bookings",
          workspace_slug: "oakroot-chair-bookings",
          workspace_status: "active",
          vertical: "barber_shop",
          business_type: "barber studio",
          city: "Nashville",
          state: "TN",
          time_zone: "Central Time (US & Canada)",
          calendar_offset: 8,
          business_days: [ 2, 3, 4, 5, 6 ],
          hour_slots: [ 9, 10, 11, 13, 14, 16 ],
          email_domain: "oakroot-barber.com",
          phone_area_code: "615",
          client_count: 8,
          lead_count: 1,
          archived_count: 1,
          invoice_fields: [ "Service", "Barber", "Seat" ],
          service_names: [
            "Signature cut and beard trim",
            "Wedding party grooming block",
            "Monthly membership visit",
            "Consult and style reset"
          ],
          price_points_cents: [ 6_500, 9_500, 12_500, 18_000 ],
          address: "1012 Fatherland St\nNashville, TN 37206",
          default_message: "Oakroot is the intentionally lighter workspace for empty-state and small-volume manual QA.",
          default_terms: "Deposits, late arrivals, and same-day changes all refer back to the signed booking policies on the customer record.",
          named_team: [
            { email: "owner@oakroot-barber.com", first_name: "Ezra", last_name: "Sloan", role: :owner, mfa_enabled: true }
          ],
          generated_team_counts: {},
          anchors: []
        }
      ].freeze

      GLOBAL_USERS = [
        {
          email: "owner@dossier-demo.com",
          first_name: "Global",
          last_name: "Owner",
          system_role: :platform_admin,
          mfa_enabled: true,
          label: "Global demo owner"
        },
        {
          email: "locked@dossier-demo.com",
          first_name: "Locked",
          last_name: "Admin",
          system_role: :platform_admin,
          mfa_enabled: true,
          privileged_locked: true,
          label: "Locked privileged demo"
        }
      ].freeze

      PROFILE_KEYS = {
        full: ORGANIZATIONS.map { |org| org.fetch(:key) },
        minimal: %i[northstar_detail harborlight_photo oakroot_barber]
      }.freeze

      def organizations_for(profile)
        keys = PROFILE_KEYS.fetch(profile.to_sym) { PROFILE_KEYS.fetch(:full) }
        ORGANIZATIONS.select { |org| keys.include?(org.fetch(:key)) }
      end

      def global_users
        GLOBAL_USERS
      end

      def password
        DEFAULT_PASSWORD
      end

      def scenario_for(org_spec, index)
        trailing_index = org_spec.fetch(:client_count) - index - 1
        return :quiet_archive if trailing_index < org_spec.fetch(:archived_count)
        return :lead_pipeline if trailing_index < (org_spec.fetch(:archived_count) + org_spec.fetch(:lead_count))

        SCENARIO_CYCLE[(index + org_spec.fetch(:calendar_offset, 0)) % SCENARIO_CYCLE.length]
      end

      def customer_name(org_index, customer_index)
        first_name = FIRST_NAMES[(org_index * 5 + customer_index * 3) % FIRST_NAMES.length]
        last_name = LAST_NAMES[(org_index * 7 + customer_index * 5) % LAST_NAMES.length]
        "#{first_name} #{last_name}"
      end

      def company_name(org_index, customer_index)
        prefix = COMPANY_PREFIXES[(org_index * 4 + customer_index * 2) % COMPANY_PREFIXES.length]
        suffix = COMPANY_SUFFIXES[(org_index * 3 + customer_index) % COMPANY_SUFFIXES.length]
        "#{prefix} #{suffix}"
      end

      def email_local_for_customer(name, index)
        "#{name.parameterize(separator: ".")}.#{index + 1}"
      end

      def phone(area_code, sequence)
        "#{area_code}-555-#{format('%04d', 1000 + sequence)}"
      end

      def reset_token_for(email)
        "reset-#{email.parameterize(separator: '-')}"
      end

      def unsupported_scenarios
        [
          "No confirmable email states were seeded because Devise confirmable is not enabled.",
          "No customer portal users were seeded because there is no client-facing auth model in the current schema.",
          "The `readonly@northstar-detail.com` account maps to a limited viewer role because the app supports area-level permissions, not true read-only write restrictions."
        ]
      end

      def demo_account_emails_for(profile)
        orgs = organizations_for(profile)
        patterns = orgs.flat_map do |org|
          [ "%@#{org.fetch(:email_domain)}" ]
        end

        patterns + [ "%@dossier-demo.com" ]
      end

      def full_permissions
        FULL_PERMISSIONS
      end
    end
  end
end
