module DossierSeeds
  module Builders
    class ScenarioBuilder
      include Helpers::RecordHelpers
      include Helpers::TimeHelpers

      def initialize(summary:)
        @summary = summary
        @clients = ClientBuilder.new
        @appointments = AppointmentBuilder.new
        @invoices = InvoiceBuilder.new
        @policies = PolicyBuilder.new
        @timeline = TimelineBuilder.new
      end

      def seed_workspace!(bundle)
        policies.seed_templates!(bundle)

        anchored_count = bundle.spec.fetch(:anchors).length
        bundle.spec.fetch(:anchors).each_with_index do |anchor, index|
          seed_customer!(bundle:, index:, scenario_key: anchor.fetch(:scenario), anchor:)
        end

        (anchored_count...bundle.spec.fetch(:client_count)).each do |index|
          seed_customer!(
            bundle: bundle,
            index: index,
            scenario_key: Data::Catalog.scenario_for(bundle.spec, index)
          )
        end
      end

      private

      attr_reader :summary, :clients, :appointments, :invoices, :policies, :timeline

      def seed_customer!(bundle:, index:, scenario_key:, anchor: nil)
        owner = primary_owner(bundle)
        status = customer_status_for(scenario_key)
        customer_name = anchor&.fetch(:name, nil) || Data::Catalog.customer_name(bundle.spec.fetch(:calendar_offset), index)
        company_name = anchor&.fetch(:company_name, nil) || Data::Catalog.company_name(bundle.spec.fetch(:calendar_offset), index)
        email_local = anchor&.fetch(:email_local, nil) || Data::Catalog.email_local_for_customer(customer_name, index)
        email = "#{email_local}@#{bundle.spec.fetch(:email_domain)}"
        customer_created_at = historical_time(org_spec: bundle.spec, index: index, cycle: 0, slot: 0) - 30.days
        customer = clients.customer!(
          bundle: bundle,
          email: email,
          name: customer_name,
          company_name: company_name,
          status: status,
          created_by: creator_for(bundle, index),
          notes: customer_note(bundle.spec, scenario_key),
          phone: Data::Catalog.phone(bundle.spec.fetch(:phone_area_code), index + 11),
          created_at: customer_created_at
        )

        historical_cycles_for(bundle.spec, index, scenario_key).times do |cycle_number|
          seed_completed_cycle!(bundle:, customer:, index:, cycle_number:)
        end

        send(
          "seed_#{scenario_key}!",
          bundle: bundle,
          customer: customer,
          index: index,
          anchor: anchor,
          actor: actor_for(bundle, index)
        )
      end

      def seed_completed_cycle!(bundle:, customer:, index:, cycle_number:)
        actor = actor_for(bundle, index + cycle_number)
        starts_at = historical_time(org_spec: bundle.spec, index: index, cycle: cycle_number + 2, slot: 0)
        consult_at = starts_at - 5.days
        title = "#{service_name(bundle, index, cycle_number)} follow-up"
        total_cents = ticket_amount(bundle, index, cycle_number)
        deposit_amount_cents = (total_cents * 0.25).to_i

        job = appointments.job!(
          bundle: bundle,
          reference_number: reference_number(bundle, index, cycle_number),
          customer: customer,
          owner: actor,
          title: title,
          status: "completed",
          subtotal_cents: total_cents,
          deposit_amount_cents: deposit_amount_cents,
          starts_on: consult_at.to_date,
          ends_on: starts_at.to_date,
          scope_summary: "#{title} completed with signed intake notes and invoice trail.",
          created_at: consult_at - 2.days,
          updated_at: starts_at
        )

        consult = appointments.appointment!(
          bundle: bundle,
          job: job,
          customer: customer,
          assigned_user: actor,
          starts_at: consult_at,
          ends_at: consult_at + 1.hour,
          status: "completed",
          location: service_location(bundle, customer),
          notes: "Pre-service walkthrough and intake confirmation.",
          confirmation_sent_at: consult_at - 2.days,
          confirmed_at: consult_at - 1.day
        )
        service = appointments.appointment!(
          bundle: bundle,
          job: job,
          customer: customer,
          assigned_user: actor,
          starts_at: starts_at,
          ends_at: starts_at + duration_for(:healthy_repeat_client_journey),
          status: "completed",
          location: service_location(bundle, customer),
          notes: "Service completed and stored in the event ledger.",
          confirmation_sent_at: starts_at - 2.days,
          confirmed_at: starts_at - 1.day
        )

        policies.policy_acknowledgment!(
          bundle: bundle,
          policy_template: bundle.policy_templates.fetch(:deposit),
          customer: customer,
          appointment: consult,
          raw_token: action_link_token(bundle, index, cycle_number, "deposit"),
          action_type: "policy_acknowledgment",
          status: "completed",
          sent_to: customer.email,
          requested_at: consult_at - 3.days,
          completed_at: consult_at - 2.days,
          expires_at: consult_at + 14.days,
          actor: actor,
          signer_name: customer.name,
          signer_email: customer.email,
          event_seed_key: event_seed(bundle, index, cycle_number, "deposit-ack")
        )

        invoice = invoices.invoice!(
          bundle: bundle,
          number: invoice_number(bundle, index, cycle_number),
          customer: customer,
          job: job,
          status: "paid",
          total_cents: total_cents,
          balance_cents: 0,
          issued_at: starts_at + 4.hours,
          due_on: due_date_for(starts_at, days_after: 10),
          paid_at: starts_at + 6.days,
          notes: "Historical repeat service cycle paid on time.",
          summary: title,
          custom_fields: invoice_fields_for(bundle, customer, title, starts_at)
        )

        payment = invoices.payment!(
          bundle: bundle,
          provider_payment_id: payment_id(bundle, index, cycle_number),
          invoice: invoice,
          amount_cents: total_cents,
          status: "succeeded",
          provider: "stripe",
          paid_at: invoice.paid_at
        )

        timeline.message!(
          bundle: bundle,
          external_id: message_id(bundle, index, cycle_number, "reminder"),
          customer: customer,
          job: job,
          action_link: nil,
          direction: "outbound",
          channel: "sms",
          status: "delivered",
          body: "Reminder: #{title} is locked in for #{starts_at.strftime('%b %-d at %-I:%M %p')}.",
          sent_at: starts_at - 1.day,
          delivered_at: starts_at - 1.day + 2.minutes
        )

        seed_standard_cycle_events!(
          bundle: bundle,
          customer: customer,
          job: job,
          consult: consult,
          service: service,
          invoice: invoice,
          payment: payment,
          actor: actor,
          index: index,
          cycle_number: cycle_number
        )
      end

      def seed_healthy_repeat_client_journey!(bundle:, customer:, index:, anchor:, actor:)
        starts_at = future_time(org_spec: bundle.spec, index: index, days_ahead: 12, slot: 0)
        prep_at = recent_time(org_spec: bundle.spec, index: index, days_ago: 8)
        cycle_number = 90
        title = "#{service_name(bundle, index, cycle_number)} active booking"
        total_cents = ticket_amount(bundle, index, cycle_number, premium: 1)

        job = appointments.job!(
          bundle: bundle,
          reference_number: reference_number(bundle, index, cycle_number),
          customer: customer,
          owner: actor,
          title: title,
          status: "in_progress",
          subtotal_cents: total_cents,
          deposit_amount_cents: (total_cents * 0.2).to_i,
          starts_on: prep_at.to_date,
          ends_on: starts_at.to_date,
          scope_summary: "Repeat customer with prep review and upcoming service window.",
          created_at: prep_at - 10.days,
          updated_at: starts_at
        )
        prep = appointments.appointment!(
          bundle: bundle,
          job: job,
          customer: customer,
          assigned_user: actor,
          starts_at: prep_at,
          ends_at: prep_at + 1.hour,
          status: "completed",
          location: service_location(bundle, customer),
          notes: "Pre-service planning and confirmation.",
          confirmation_sent_at: prep_at - 3.days,
          confirmed_at: prep_at - 2.days
        )
        upcoming = appointments.appointment!(
          bundle: bundle,
          job: job,
          customer: customer,
          assigned_user: actor,
          starts_at: starts_at,
          ends_at: starts_at + duration_for(:healthy_repeat_client_journey),
          status: "confirmed",
          location: service_location(bundle, customer),
          notes: "Upcoming repeat service slot.",
          confirmation_sent_at: starts_at - 3.days,
          confirmed_at: starts_at - 1.day
        )
        policies.policy_acknowledgment!(
          bundle: bundle,
          policy_template: bundle.policy_templates.fetch(:completion),
          customer: customer,
          appointment: prep,
          raw_token: action_link_token(bundle, index, cycle_number, "completion"),
          action_type: "policy_acknowledgment",
          status: "completed",
          sent_to: customer.email,
          requested_at: prep_at - 4.days,
          completed_at: prep_at - 2.days,
          expires_at: starts_at + 7.days,
          actor: actor,
          signer_name: customer.name,
          signer_email: customer.email,
          event_seed_key: event_seed(bundle, index, cycle_number, "completion-ack")
        )
        invoice = invoices.invoice!(
          bundle: bundle,
          number: invoice_number(bundle, index, cycle_number),
          customer: customer,
          job: job,
          status: "issued",
          total_cents: total_cents,
          balance_cents: total_cents,
          issued_at: prep_at + 6.hours,
          due_on: due_date_for(starts_at, days_after: 7),
          notes: "Upcoming repeat booking invoice.",
          summary: title,
          custom_fields: invoice_fields_for(bundle, customer, title, starts_at)
        )

        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "quote"), subject: job, event_type: "quote_sent", occurred_at: prep_at - 9.days, actor: actor, payload: { summary: "#{title} quote sent." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "confirmed"), subject: upcoming, event_type: "appointment_confirmed", occurred_at: starts_at - 1.day, actor: actor, payload: { summary: "Upcoming repeat booking confirmed." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "invoice"), subject: invoice, event_type: "invoice_generated", occurred_at: invoice.issued_at, actor: actor, payload: { summary: "#{invoice.number} generated for repeat service." })

        register_notable_scenario!(
          bundle: bundle,
          anchor: anchor,
          text: "#{customer.display_name}: repeat client with completed prep work, a confirmed upcoming appointment, and an issued invoice."
        )
      end

      def seed_new_lead_to_booked_to_paid!(bundle:, customer:, index:, anchor:, actor:)
        starts_at = recent_time(org_spec: bundle.spec, index: index, days_ago: 24)
        cycle_number = 91
        title = service_name(bundle, index, cycle_number)
        total_cents = ticket_amount(bundle, index, cycle_number)
        job = appointments.job!(
          bundle: bundle,
          reference_number: reference_number(bundle, index, cycle_number),
          customer: customer,
          owner: actor,
          title: title,
          status: "completed",
          subtotal_cents: total_cents,
          deposit_amount_cents: (total_cents * 0.3).to_i,
          starts_on: (starts_at - 3.days).to_date,
          ends_on: starts_at.to_date,
          scope_summary: "Lead converted, booked, completed, and paid within one month.",
          created_at: starts_at - 28.days,
          updated_at: starts_at + 5.days
        )
        appointment = appointments.appointment!(
          bundle: bundle,
          job: job,
          customer: customer,
          assigned_user: actor,
          starts_at: starts_at,
          ends_at: starts_at + duration_for(:new_lead_to_booked_to_paid),
          status: "completed",
          location: service_location(bundle, customer),
          notes: "Booked from a recent lead and completed on time.",
          confirmation_sent_at: starts_at - 4.days,
          confirmed_at: starts_at - 2.days
        )
        policies.policy_acknowledgment!(
          bundle: bundle,
          policy_template: bundle.policy_templates.fetch(:deposit),
          customer: customer,
          appointment: appointment,
          raw_token: action_link_token(bundle, index, cycle_number, "lead-paid"),
          action_type: "policy_acknowledgment",
          status: "completed",
          sent_to: customer.email,
          requested_at: starts_at - 7.days,
          completed_at: starts_at - 6.days,
          expires_at: starts_at + 5.days,
          actor: actor,
          signer_name: customer.name,
          signer_email: customer.email,
          event_seed_key: event_seed(bundle, index, cycle_number, "lead-terms")
        )
        invoice = invoices.invoice!(
          bundle: bundle,
          number: invoice_number(bundle, index, cycle_number),
          customer: customer,
          job: job,
          status: "paid",
          total_cents: total_cents,
          balance_cents: 0,
          issued_at: starts_at - 1.day,
          due_on: due_date_for(starts_at, days_after: 7),
          paid_at: starts_at + 2.days,
          notes: "Fast conversion from lead to paid job.",
          summary: title,
          custom_fields: invoice_fields_for(bundle, customer, title, starts_at)
        )
        payment = invoices.payment!(
          bundle: bundle,
          provider_payment_id: payment_id(bundle, index, cycle_number),
          invoice: invoice,
          amount_cents: total_cents,
          status: "succeeded",
          provider: "stripe",
          paid_at: invoice.paid_at
        )

        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "inquiry"), subject: customer, event_type: "inquiry_received", occurred_at: starts_at - 30.days, actor: actor, payload: { summary: "Lead created from a recent inbound inquiry." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "quote"), subject: job, event_type: "quote_sent", occurred_at: starts_at - 27.days, actor: actor, payload: { summary: "#{title} proposal sent." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "deposit-requested"), subject: job, event_type: "deposit_requested", occurred_at: starts_at - 7.days, actor: actor, payload: { summary: "Deposit request sent after booking." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "deposit-paid"), subject: payment, event_type: "deposit_paid", occurred_at: starts_at - 6.days, actor: actor, payload: { summary: "Deposit cleared before service started." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "service-completed"), subject: job, event_type: "service_completed", occurred_at: starts_at + 3.hours, actor: actor, payload: { summary: "#{title} marked complete." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "invoice"), subject: invoice, event_type: "invoice_generated", occurred_at: invoice.issued_at, actor: actor, payload: { summary: "#{invoice.number} issued for the completed service." })
      end

      def seed_signed_policy_then_no_show_with_retained_deposit!(bundle:, customer:, index:, anchor:, actor:)
        no_show_at = recent_time(org_spec: bundle.spec, index: index, days_ago: 19)
        rescheduled_at = future_time(org_spec: bundle.spec, index: index, days_ahead: 10)
        cycle_number = 92
        total_cents = ticket_amount(bundle, index, cycle_number)
        deposit_amount_cents = (total_cents * 0.35).to_i
        job = appointments.job!(
          bundle: bundle,
          reference_number: reference_number(bundle, index, cycle_number),
          customer: customer,
          owner: actor,
          title: "#{service_name(bundle, index, cycle_number)} reschedule",
          status: "scheduled",
          subtotal_cents: total_cents,
          deposit_amount_cents: deposit_amount_cents,
          starts_on: no_show_at.to_date,
          ends_on: rescheduled_at.to_date,
          scope_summary: "No-show case with retained deposit and documented reschedule.",
          created_at: no_show_at - 14.days,
          updated_at: rescheduled_at
        )
        missed = appointments.appointment!(
          bundle: bundle,
          job: job,
          customer: customer,
          assigned_user: actor,
          starts_at: no_show_at,
          ends_at: no_show_at + duration_for(:signed_policy_then_no_show_with_retained_deposit),
          status: "no_show",
          location: service_location(bundle, customer),
          notes: "Customer confirmed and then missed the service window.",
          confirmation_sent_at: no_show_at - 3.days,
          confirmed_at: no_show_at - 1.day,
          no_show_logged_at: no_show_at + 95.minutes
        )
        future_visit = appointments.appointment!(
          bundle: bundle,
          job: job,
          customer: customer,
          assigned_user: actor,
          starts_at: rescheduled_at,
          ends_at: rescheduled_at + duration_for(:signed_policy_then_no_show_with_retained_deposit),
          status: "confirmed",
          location: service_location(bundle, customer),
          notes: "Rescheduled after the retained deposit was applied.",
          confirmation_sent_at: rescheduled_at - 2.days,
          confirmed_at: rescheduled_at - 1.day
        )
        policies.policy_acknowledgment!(
          bundle: bundle,
          policy_template: bundle.policy_templates.fetch(:cancellation),
          customer: customer,
          appointment: missed,
          raw_token: action_link_token(bundle, index, cycle_number, "no-show-policy"),
          action_type: "policy_acknowledgment",
          status: "completed",
          sent_to: customer.email,
          requested_at: no_show_at - 5.days,
          completed_at: no_show_at - 4.days,
          expires_at: no_show_at + 10.days,
          actor: actor,
          signer_name: customer.name,
          signer_email: customer.email,
          event_seed_key: event_seed(bundle, index, cycle_number, "no-show-terms")
        )
        invoice = invoices.invoice!(
          bundle: bundle,
          number: invoice_number(bundle, index, cycle_number),
          customer: customer,
          job: job,
          status: "overdue",
          total_cents: total_cents,
          balance_cents: total_cents - deposit_amount_cents,
          issued_at: no_show_at + 2.hours,
          due_on: due_date_for(no_show_at, days_after: 5),
          notes: "Retained deposit applied after the missed appointment.",
          summary: job.title,
          custom_fields: invoice_fields_for(bundle, customer, job.title, no_show_at)
        )
        payment = invoices.payment!(
          bundle: bundle,
          provider_payment_id: payment_id(bundle, index, cycle_number),
          invoice: invoice,
          amount_cents: deposit_amount_cents,
          status: "succeeded",
          provider: "stripe",
          paid_at: no_show_at - 4.days
        )
        case_record = timeline.case_record!(
          bundle: bundle,
          title: "#{customer.name} no-show review",
          customer: customer,
          job: job,
          appointment: missed,
          invoice: invoice,
          opened_by: actor,
          assignee: actor,
          case_type: "no_show",
          status: "in_review",
          priority: "high",
          outcome: "pending",
          summary: "Review retained deposit and reschedule history.",
          opened_at: no_show_at + 3.hours,
          due_at: no_show_at + 7.days,
          evidence_requirements: [ "Signed cancellation policy", "Confirmation history", "Invoice balance note" ]
        )
        timeline.case_task!(
          bundle: bundle,
          case_record: case_record,
          title: "Export confirmation history",
          assignee: actor,
          status: "in_progress",
          description: "Capture the reminder trail, no-show timestamp, and rescheduled appointment proof.",
          due_on: no_show_at.to_date + 2.days
        )
        timeline.attachment!(
          bundle: bundle,
          attachable: case_record,
          title: "No-show timeline note",
          attachment_kind: "timeline_note",
          file_key: "demo/#{bundle.spec.fetch(:account_slug)}/#{reference_number(bundle, index, cycle_number)}-no-show.txt",
          content_type: "text/plain",
          byte_size: 22_400,
          uploaded_at: no_show_at + 4.hours
        )

        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "quote"), subject: job, event_type: "quote_sent", occurred_at: no_show_at - 12.days, actor: actor, payload: { summary: "Quote sent before the retained-deposit booking." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "deposit-requested"), subject: job, event_type: "deposit_requested", occurred_at: no_show_at - 5.days, actor: actor, payload: { summary: "Deposit requested before the first appointment." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "deposit-paid"), subject: payment, event_type: "deposit_paid", occurred_at: payment.paid_at, actor: actor, payload: { summary: "Deposit captured before the missed appointment." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "appointment-confirmed"), subject: future_visit, event_type: "appointment_confirmed", occurred_at: future_visit.confirmed_at, actor: actor, payload: { summary: "Rescheduled appointment confirmed after the no-show review." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "invoice"), subject: invoice, event_type: "invoice_generated", occurred_at: invoice.issued_at, actor: actor, payload: { summary: "Invoice generated with retained deposit applied." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "case"), subject: case_record, event_type: "case_opened", occurred_at: case_record.opened_at, actor: actor, payload: { summary: "No-show case opened for retained deposit review." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "evidence"), subject: customer, event_type: "evidence_exported", occurred_at: no_show_at + 5.hours, actor: actor, payload: { summary: "Evidence packet assembled for the missed booking." })

        register_notable_scenario!(
          bundle: bundle,
          anchor: anchor,
          text: "#{customer.display_name}: signed policy, no-show, retained deposit, open case, and future reschedule."
        )
      end

      def seed_paid_invoice_then_testimonial_request_then_completed_testimonial!(bundle:, customer:, index:, anchor:, actor:)
        starts_at = recent_time(org_spec: bundle.spec, index: index, days_ago: 16)
        cycle_number = 93
        total_cents = ticket_amount(bundle, index, cycle_number, premium: 1)
        job = appointments.job!(
          bundle: bundle,
          reference_number: reference_number(bundle, index, cycle_number),
          customer: customer,
          owner: actor,
          title: service_name(bundle, index, cycle_number),
          status: "completed",
          subtotal_cents: total_cents,
          deposit_amount_cents: 0,
          starts_on: starts_at.to_date,
          ends_on: starts_at.to_date,
          scope_summary: "Completed service used as a testimonial showcase demo.",
          created_at: starts_at - 12.days,
          updated_at: starts_at + 4.days
        )
        appointment = appointments.appointment!(
          bundle: bundle,
          job: job,
          customer: customer,
          assigned_user: actor,
          starts_at: starts_at,
          ends_at: starts_at + duration_for(:paid_invoice_then_testimonial_request_then_completed_testimonial),
          status: "completed",
          location: service_location(bundle, customer),
          notes: "Completed and delivered without follow-up issues.",
          confirmation_sent_at: starts_at - 2.days,
          confirmed_at: starts_at - 1.day
        )
        policies.policy_acknowledgment!(
          bundle: bundle,
          policy_template: bundle.policy_templates.fetch(:completion),
          customer: customer,
          appointment: appointment,
          raw_token: action_link_token(bundle, index, cycle_number, "testimonial-completion"),
          action_type: "policy_acknowledgment",
          status: "completed",
          sent_to: customer.email,
          requested_at: starts_at - 4.days,
          completed_at: starts_at - 3.days,
          expires_at: starts_at + 5.days,
          actor: actor,
          signer_name: customer.name,
          signer_email: customer.email,
          event_seed_key: event_seed(bundle, index, cycle_number, "testimonial-terms")
        )
        invoice = invoices.invoice!(
          bundle: bundle,
          number: invoice_number(bundle, index, cycle_number),
          customer: customer,
          job: job,
          status: "paid",
          total_cents: total_cents,
          balance_cents: 0,
          issued_at: starts_at + 1.hour,
          due_on: due_date_for(starts_at, days_after: 7),
          paid_at: starts_at + 3.days,
          notes: "Completed job paid in full before the testimonial request.",
          summary: job.title,
          custom_fields: invoice_fields_for(bundle, customer, job.title, starts_at)
        )
        payment = invoices.payment!(
          bundle: bundle,
          provider_payment_id: payment_id(bundle, index, cycle_number),
          invoice: invoice,
          amount_cents: total_cents,
          status: "succeeded",
          provider: "stripe",
          paid_at: invoice.paid_at
        )
        request = timeline.testimonial_request!(
          bundle: bundle,
          token: "testimonial-#{bundle.spec.fetch(:workspace_slug)}-#{index + 1}",
          customer: customer,
          job: job,
          appointment: appointment,
          delivery_channel: index.even? ? "email" : "sms",
          status: "submitted",
          requested_at: starts_at + 4.days,
          completed_at: starts_at + 7.days,
          expires_at: starts_at + 20.days
        )
        testimonial = timeline.testimonial!(
          bundle: bundle,
          testimonial_request: request,
          customer: customer,
          media_type: index.even? ? "text" : "video",
          permission_status: "approved",
          status: "approved",
          quote_text: testimonial_quote(bundle.spec),
          submitted_at: request.completed_at,
          tag_list: "#{bundle.spec.fetch(:vertical)},showcase",
          video_url: index.even? ? nil : "https://example.com/videos/#{bundle.spec.fetch(:account_slug)}-#{index + 1}"
        )

        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "service-completed"), subject: job, event_type: "service_completed", occurred_at: starts_at + 3.hours, actor: actor, payload: { summary: "#{job.title} marked complete." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "approval"), subject: job, event_type: "customer_approval_received", occurred_at: starts_at + 4.hours, actor: actor, payload: { summary: "Customer approved the final deliverable." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "invoice"), subject: invoice, event_type: "invoice_generated", occurred_at: invoice.issued_at, actor: actor, payload: { summary: "#{invoice.number} issued." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "testimonial-requested"), subject: request, event_type: "testimonial_requested", occurred_at: request.requested_at, actor: actor, payload: { summary: "Testimonial request sent after payment cleared." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "testimonial-received"), subject: testimonial, event_type: "testimonial_received", occurred_at: testimonial.submitted_at, actor: actor, payload: { summary: "Customer submitted an approved testimonial." })

        register_notable_scenario!(
          bundle: bundle,
          anchor: anchor,
          text: "#{customer.display_name}: completed job, paid invoice, testimonial request, and approved testimonial."
        )
      end

      def seed_overdue_invoice_with_follow_up_activity!(bundle:, customer:, index:, anchor:, actor:)
        starts_at = recent_time(org_spec: bundle.spec, index: index, days_ago: 33)
        cycle_number = 94
        total_cents = ticket_amount(bundle, index, cycle_number)
        outstanding_balance = (total_cents * 0.55).to_i
        job = appointments.job!(
          bundle: bundle,
          reference_number: reference_number(bundle, index, cycle_number),
          customer: customer,
          owner: actor,
          title: "#{service_name(bundle, index, cycle_number)} monthly cycle",
          status: "completed",
          subtotal_cents: total_cents,
          deposit_amount_cents: 0,
          starts_on: starts_at.to_date,
          ends_on: starts_at.to_date,
          scope_summary: "Completed work now sitting in recovery follow-up.",
          created_at: starts_at - 20.days,
          updated_at: starts_at + 18.days
        )
        appointment = appointments.appointment!(
          bundle: bundle,
          job: job,
          customer: customer,
          assigned_user: actor,
          starts_at: starts_at,
          ends_at: starts_at + duration_for(:overdue_invoice_with_follow_up_activity),
          status: "completed",
          location: service_location(bundle, customer),
          notes: "Completed service now tied to overdue follow-up.",
          confirmation_sent_at: starts_at - 2.days,
          confirmed_at: starts_at - 1.day
        )
        invoice = invoices.invoice!(
          bundle: bundle,
          number: invoice_number(bundle, index, cycle_number),
          customer: customer,
          job: job,
          status: "overdue",
          total_cents: total_cents,
          balance_cents: outstanding_balance,
          issued_at: starts_at + 2.hours,
          due_on: due_date_for(starts_at, days_after: 10),
          notes: "Invoice left open for recovery queue testing.",
          summary: job.title,
          custom_fields: invoice_fields_for(bundle, customer, job.title, starts_at)
        )
        failed_payment = invoices.payment!(
          bundle: bundle,
          provider_payment_id: payment_id(bundle, index, cycle_number),
          invoice: invoice,
          amount_cents: outstanding_balance,
          status: "failed",
          provider: "stripe",
          failure_reason: "Card declined on automatic retry."
        )
        invoices.payment_attempt!(
          bundle: bundle,
          provider_reference: "retry-#{bundle.spec.fetch(:workspace_slug)}-#{index + 1}",
          invoice: invoice,
          payment: failed_payment,
          attempted_at: invoice.due_on.to_time + 9.hours,
          status: "failed",
          failure_code: "card_declined",
          failure_message: "Issuer declined the scheduled retry."
        )
        sequence = invoices.recovery_sequence!(
          bundle: bundle,
          sequence_type: "overdue_invoice",
          subject: invoice,
          status: "active",
          started_at: invoice.due_on.to_time + 8.hours,
          last_step_at: invoice.due_on.to_time + 1.day + 10.hours,
          metadata_jsonb: { cadence: "3-day follow-up", owner: actor.email }
        )
        timeline.message!(
          bundle: bundle,
          external_id: message_id(bundle, index, cycle_number, "overdue"),
          customer: customer,
          job: job,
          action_link: nil,
          direction: "outbound",
          channel: "email",
          status: "sent",
          body: "#{invoice.number} is overdue and still has #{dollar_amount(outstanding_balance)} outstanding.",
          sent_at: sequence.last_step_at
        )
        timeline.webhook_delivery!(
          bundle: bundle,
          provider: "stripe",
          idempotency_key: "stripe-overdue-#{bundle.spec.fetch(:workspace_slug)}-#{index + 1}",
          integration: bundle.workspace.integrations.find_by(provider: "stripe"),
          event_type: "invoice.payment_failed",
          external_id: "evt_overdue_#{bundle.spec.fetch(:workspace_slug)}_#{index + 1}",
          status: "processed",
          signature_valid: true,
          processed_at: sequence.started_at,
          payload_jsonb: { invoice_number: invoice.number, amount_due_cents: outstanding_balance }
        )

        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "invoice"), subject: invoice, event_type: "invoice_generated", occurred_at: invoice.issued_at, actor: actor, payload: { summary: "#{invoice.number} generated for completed work." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "payment-failed"), subject: invoice, event_type: "payment_failed", occurred_at: sequence.started_at, actor: actor, payload: { summary: "Scheduled retry failed for #{invoice.number}." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "invoice-overdue"), subject: invoice, event_type: "invoice_overdue", occurred_at: invoice.due_on.to_time + 7.hours, actor: actor, payload: { summary: "#{invoice.number} moved into overdue status." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "recovery-started"), subject: sequence, event_type: "recovery_sequence_started", occurred_at: sequence.started_at, actor: actor, payload: { summary: "Recovery sequence started for the overdue invoice." })

        register_notable_scenario!(
          bundle: bundle,
          anchor: anchor,
          text: "#{customer.display_name}: overdue invoice, failed retry, active recovery sequence, and follow-up message."
        )
      end

      def seed_cancelled_appointment_and_reschedule_flow!(bundle:, customer:, index:, anchor:, actor:)
        cancelled_at = recent_time(org_spec: bundle.spec, index: index, days_ago: 9)
        new_start = future_time(org_spec: bundle.spec, index: index, days_ahead: 6)
        cycle_number = 95
        total_cents = ticket_amount(bundle, index, cycle_number)
        job = appointments.job!(
          bundle: bundle,
          reference_number: reference_number(bundle, index, cycle_number),
          customer: customer,
          owner: actor,
          title: "#{service_name(bundle, index, cycle_number)} rescheduled",
          status: "scheduled",
          subtotal_cents: total_cents,
          deposit_amount_cents: (total_cents * 0.15).to_i,
          starts_on: cancelled_at.to_date,
          ends_on: new_start.to_date,
          scope_summary: "Canceled once, then rebooked with a fresh confirmation trail.",
          created_at: cancelled_at - 10.days,
          updated_at: new_start
        )
        cancelled = appointments.appointment!(
          bundle: bundle,
          job: job,
          customer: customer,
          assigned_user: actor,
          starts_at: cancelled_at,
          ends_at: cancelled_at + duration_for(:cancelled_appointment_and_reschedule_flow),
          status: "cancelled",
          location: service_location(bundle, customer),
          notes: "Canceled after the customer needed a later slot.",
          confirmation_sent_at: cancelled_at - 2.days,
          confirmed_at: cancelled_at - 1.day
        )
        upcoming = appointments.appointment!(
          bundle: bundle,
          job: job,
          customer: customer,
          assigned_user: actor,
          starts_at: new_start,
          ends_at: new_start + duration_for(:cancelled_appointment_and_reschedule_flow),
          status: "confirmed",
          location: service_location(bundle, customer),
          notes: "Rescheduled and reconfirmed.",
          confirmation_sent_at: new_start - 2.days,
          confirmed_at: new_start - 1.day
        )
        policies.policy_acknowledgment!(
          bundle: bundle,
          policy_template: bundle.policy_templates.fetch(:cancellation),
          customer: customer,
          appointment: upcoming,
          raw_token: action_link_token(bundle, index, cycle_number, "reschedule-policy"),
          action_type: "policy_acknowledgment",
          status: "viewed",
          sent_to: customer.email,
          requested_at: cancelled_at + 1.day,
          viewed_at: cancelled_at + 2.days,
          expires_at: new_start + 5.days,
          actor: actor
        )
        invoice = invoices.invoice!(
          bundle: bundle,
          number: invoice_number(bundle, index, cycle_number),
          customer: customer,
          job: job,
          status: "draft",
          total_cents: total_cents,
          balance_cents: total_cents,
          issued_at: cancelled_at + 2.days,
          due_on: due_date_for(new_start, days_after: 10),
          notes: "Draft invoice held until the rescheduled visit is completed.",
          summary: job.title,
          custom_fields: invoice_fields_for(bundle, customer, job.title, new_start)
        )

        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "quote"), subject: job, event_type: "quote_sent", occurred_at: cancelled_at - 8.days, actor: actor, payload: { summary: "Quote sent before the original booking." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "confirmed"), subject: upcoming, event_type: "appointment_confirmed", occurred_at: upcoming.confirmed_at, actor: actor, payload: { summary: "Rescheduled appointment confirmed." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "reminder"), subject: upcoming, event_type: "reminder_sent", occurred_at: new_start - 1.day, actor: actor, payload: { summary: "Reminder sent for the rescheduled appointment." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "invoice"), subject: invoice, event_type: "invoice_generated", occurred_at: invoice.issued_at, actor: actor, payload: { summary: "Draft invoice prepared for the rescheduled work." })
      end

      def seed_dispute_or_incident_case_with_evidence_timeline!(bundle:, customer:, index:, anchor:, actor:)
        starts_at = recent_time(org_spec: bundle.spec, index: index, days_ago: 27)
        cycle_number = 96
        total_cents = ticket_amount(bundle, index, cycle_number, premium: 1)
        refund_amount = (total_cents * 0.2).to_i
        job = appointments.job!(
          bundle: bundle,
          reference_number: reference_number(bundle, index, cycle_number),
          customer: customer,
          owner: actor,
          title: "#{service_name(bundle, index, cycle_number)} incident review",
          status: "disputed",
          subtotal_cents: total_cents,
          deposit_amount_cents: 0,
          starts_on: starts_at.to_date,
          ends_on: starts_at.to_date,
          scope_summary: "Completed service now under dispute review with evidence collection.",
          created_at: starts_at - 18.days,
          updated_at: starts_at + 12.days
        )
        appointment = appointments.appointment!(
          bundle: bundle,
          job: job,
          customer: customer,
          assigned_user: actor,
          starts_at: starts_at,
          ends_at: starts_at + duration_for(:dispute_or_incident_case_with_evidence_timeline),
          status: "completed",
          location: service_location(bundle, customer),
          notes: "Completed service later escalated into a dispute.",
          confirmation_sent_at: starts_at - 3.days,
          confirmed_at: starts_at - 1.day
        )
        invoice = invoices.invoice!(
          bundle: bundle,
          number: invoice_number(bundle, index, cycle_number),
          customer: customer,
          job: job,
          status: "uncollectible",
          total_cents: total_cents,
          balance_cents: refund_amount,
          issued_at: starts_at + 2.hours,
          due_on: due_date_for(starts_at, days_after: 7),
          notes: "Chargeback or refund dispute in progress.",
          summary: job.title,
          custom_fields: invoice_fields_for(bundle, customer, job.title, starts_at)
        )
        payment = invoices.payment!(
          bundle: bundle,
          provider_payment_id: payment_id(bundle, index, cycle_number),
          invoice: invoice,
          amount_cents: total_cents - refund_amount,
          status: "refunded",
          provider: "stripe",
          paid_at: starts_at + 3.days,
          failure_reason: "Partial goodwill refund while the dispute remains open."
        )
        case_record = timeline.case_record!(
          bundle: bundle,
          title: "#{customer.name} dispute packet",
          customer: customer,
          job: job,
          appointment: appointment,
          invoice: invoice,
          opened_by: actor,
          assignee: actor,
          case_type: "dispute",
          status: "open",
          priority: "urgent",
          outcome: "pending",
          summary: "Assemble the dispute timeline, approval trail, and refund notes.",
          opened_at: starts_at + 6.days,
          due_at: starts_at + 9.days,
          evidence_requirements: [ "Before and after attachments", "Approval message", "Refund decision note" ]
        )
        timeline.case_task!(
          bundle: bundle,
          case_record: case_record,
          title: "Draft dispute chronology",
          assignee: actor,
          status: "open",
          description: "Organize approval proof, payment history, and issue notes for a printable packet.",
          due_on: starts_at.to_date + 10.days
        )
        timeline.attachment!(
          bundle: bundle,
          attachable: case_record,
          title: "Approval screenshot",
          attachment_kind: "approval",
          file_key: "demo/#{bundle.spec.fetch(:account_slug)}/#{reference_number(bundle, index, cycle_number)}-approval.png",
          content_type: "image/png",
          byte_size: 162_000,
          uploaded_at: starts_at + 7.days
        )
        timeline.attachment!(
          bundle: bundle,
          attachable: case_record,
          title: "Chargeback email export",
          attachment_kind: "evidence",
          file_key: "demo/#{bundle.spec.fetch(:account_slug)}/#{reference_number(bundle, index, cycle_number)}-chargeback.eml",
          content_type: "message/rfc822",
          byte_size: 52_000,
          uploaded_at: starts_at + 7.days + 30.minutes
        )
        timeline.message!(
          bundle: bundle,
          external_id: message_id(bundle, index, cycle_number, "dispute"),
          customer: customer,
          job: job,
          action_link: nil,
          direction: "inbound",
          channel: "email",
          status: "delivered",
          body: "Customer replied that the issuer still has the dispute under review.",
          sent_at: starts_at + 6.days,
          delivered_at: starts_at + 6.days
        )
        timeline.webhook_delivery!(
          bundle: bundle,
          provider: "stripe",
          idempotency_key: "stripe-refund-#{bundle.spec.fetch(:workspace_slug)}-#{index + 1}",
          integration: bundle.workspace.integrations.find_by(provider: "stripe"),
          event_type: "charge.refunded",
          external_id: "evt_refund_#{bundle.spec.fetch(:workspace_slug)}_#{index + 1}",
          status: "processed",
          signature_valid: true,
          processed_at: starts_at + 3.days,
          payload_jsonb: { invoice_number: invoice.number, amount_refunded_cents: refund_amount }
        )

        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "service-completed"), subject: job, event_type: "service_completed", occurred_at: starts_at + 2.hours, actor: actor, payload: { summary: "#{job.title} marked complete before the incident was raised." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "invoice"), subject: invoice, event_type: "invoice_generated", occurred_at: invoice.issued_at, actor: actor, payload: { summary: "#{invoice.number} issued before the dispute." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "case"), subject: case_record, event_type: "case_opened", occurred_at: case_record.opened_at, actor: actor, payload: { summary: "Dispute case opened with evidence requirements." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "evidence"), subject: customer, event_type: "evidence_exported", occurred_at: starts_at + 7.days + 1.hour, actor: actor, payload: { summary: "Printable evidence packet prepared for the dispute." })

        register_notable_scenario!(
          bundle: bundle,
          anchor: anchor,
          text: "#{customer.display_name}: disputed job with attachments, refund activity, inbound messages, and an open case."
        )
      end

      def seed_quiet_archive!(bundle:, customer:, index:, anchor:, actor:)
        starts_at = historical_time(org_spec: bundle.spec, index: index, cycle: 8, slot: 0)
        cycle_number = 97
        total_cents = ticket_amount(bundle, index, cycle_number)
        job = appointments.job!(
          bundle: bundle,
          reference_number: reference_number(bundle, index, cycle_number),
          customer: customer,
          owner: actor,
          title: "#{service_name(bundle, index, cycle_number)} archive",
          status: "completed",
          subtotal_cents: total_cents,
          deposit_amount_cents: 0,
          starts_on: starts_at.to_date,
          ends_on: starts_at.to_date,
          scope_summary: "Older completed work kept around for historical timeline depth.",
          created_at: starts_at - 12.days,
          updated_at: starts_at + 5.days
        )
        appointment = appointments.appointment!(
          bundle: bundle,
          job: job,
          customer: customer,
          assigned_user: actor,
          starts_at: starts_at,
          ends_at: starts_at + duration_for(:quiet_archive),
          status: "completed",
          location: service_location(bundle, customer),
          notes: "Historical archived client work.",
          confirmation_sent_at: starts_at - 4.days,
          confirmed_at: starts_at - 2.days
        )
        invoice = invoices.invoice!(
          bundle: bundle,
          number: invoice_number(bundle, index, cycle_number),
          customer: customer,
          job: job,
          status: "paid",
          total_cents: total_cents,
          balance_cents: 0,
          issued_at: starts_at + 1.hour,
          due_on: due_date_for(starts_at, days_after: 10),
          paid_at: starts_at + 6.days,
          notes: "Archived customer invoice retained for historic reporting.",
          summary: job.title,
          custom_fields: invoice_fields_for(bundle, customer, job.title, starts_at)
        )
        invoices.payment!(
          bundle: bundle,
          provider_payment_id: payment_id(bundle, index, cycle_number),
          invoice: invoice,
          amount_cents: total_cents,
          status: "succeeded",
          provider: "stripe",
          paid_at: invoice.paid_at
        )
        policies.policy_acknowledgment!(
          bundle: bundle,
          policy_template: bundle.policy_templates.fetch(:completion),
          customer: customer,
          appointment: appointment,
          raw_token: action_link_token(bundle, index, cycle_number, "archive-policy"),
          action_type: "policy_acknowledgment",
          status: "completed",
          sent_to: customer.email,
          requested_at: starts_at - 5.days,
          completed_at: starts_at - 4.days,
          expires_at: starts_at + 10.days,
          actor: actor,
          signer_name: customer.name,
          signer_email: customer.email,
          event_seed_key: event_seed(bundle, index, cycle_number, "archive-terms")
        )
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "quote"), subject: job, event_type: "quote_sent", occurred_at: starts_at - 11.days, actor: actor, payload: { summary: "Historical archived quote preserved for timeline depth." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "service-completed"), subject: job, event_type: "service_completed", occurred_at: starts_at + 2.hours, actor: actor, payload: { summary: "Historical archived service marked complete." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "invoice"), subject: invoice, event_type: "invoice_generated", occurred_at: invoice.issued_at, actor: actor, payload: { summary: "#{invoice.number} generated for archived work." })
      end

      def seed_lead_pipeline!(bundle:, customer:, index:, anchor:, actor:)
        consult_at = future_time(org_spec: bundle.spec, index: index, days_ahead: 7, slot: 0)
        cycle_number = 98
        job = appointments.job!(
          bundle: bundle,
          reference_number: reference_number(bundle, index, cycle_number),
          customer: customer,
          owner: actor,
          title: "#{service_name(bundle, index, cycle_number)} consult",
          status: "draft",
          subtotal_cents: ticket_amount(bundle, index, cycle_number),
          deposit_amount_cents: 0,
          starts_on: consult_at.to_date,
          ends_on: consult_at.to_date,
          scope_summary: "Lead-stage consult that has not yet converted into a live invoice.",
          created_at: consult_at - 9.days,
          updated_at: consult_at - 2.days
        )
        appointment = appointments.appointment!(
          bundle: bundle,
          job: job,
          customer: customer,
          assigned_user: actor,
          starts_at: consult_at,
          ends_at: consult_at + duration_for(:lead_pipeline),
          status: "confirmed",
          location: service_location(bundle, customer),
          notes: "Lead-stage consult still pending final approval.",
          created_at: consult_at - 8.days,
          updated_at: consult_at - 1.day
        )
        policies.policy_acknowledgment!(
          bundle: bundle,
          policy_template: bundle.policy_templates.fetch(:deposit),
          customer: customer,
          appointment: appointment,
          raw_token: action_link_token(bundle, index, cycle_number, "lead-policy"),
          action_type: "policy_acknowledgment",
          status: "pending",
          sent_to: customer.email,
          requested_at: consult_at - 4.days,
          expires_at: consult_at + 6.days,
          actor: actor
        )
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "inquiry"), subject: customer, event_type: "inquiry_received", occurred_at: consult_at - 14.days, actor: actor, payload: { summary: "Lead came in and is still in the pre-booking stage." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "quote"), subject: job, event_type: "quote_sent", occurred_at: consult_at - 9.days, actor: actor, payload: { summary: "Lead-stage quote sent but not yet accepted." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "confirmed"), subject: appointment, event_type: "appointment_confirmed", occurred_at: consult_at - 1.day, actor: actor, payload: { summary: "Consultation slot confirmed while the client is still marked as a lead." })
      end

      def seed_standard_cycle_events!(bundle:, customer:, job:, consult:, service:, invoice:, payment:, actor:, index:, cycle_number:)
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "inquiry"), subject: customer, event_type: "inquiry_received", occurred_at: consult.starts_at - 7.days, actor: actor, payload: { summary: "Customer entered the pipeline." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "quote"), subject: job, event_type: "quote_sent", occurred_at: consult.starts_at - 5.days, actor: actor, payload: { summary: "#{job.title} quote sent." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "appointment-confirmed"), subject: consult, event_type: "appointment_confirmed", occurred_at: consult.confirmed_at || consult.starts_at - 1.day, actor: actor, payload: { summary: "Consultation confirmed." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "service-started"), subject: job, event_type: "service_started", occurred_at: service.starts_at, actor: actor, payload: { summary: "#{job.title} started." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "service-completed"), subject: job, event_type: "service_completed", occurred_at: service.ends_at || service.starts_at + 2.hours, actor: actor, payload: { summary: "#{job.title} completed." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "invoice-generated"), subject: invoice, event_type: "invoice_generated", occurred_at: invoice.issued_at, actor: actor, payload: { summary: "#{invoice.number} issued." })
        ensure_event!(workspace: bundle.workspace, seed_key: event_seed(bundle, index, cycle_number, "approval"), subject: job, event_type: "customer_approval_received", occurred_at: invoice.paid_at || invoice.issued_at + 2.days, actor: actor, payload: { summary: "Customer approved completion and payment details." })
      end

      def primary_owner(bundle)
        bundle.users[:owner].first || bundle.users[:admin].first || bundle.users[:operator].first
      end

      def creator_for(bundle, index)
        pool = bundle.users[:manager] + bundle.users[:admin] + bundle.users[:operator] + bundle.users[:owner]
        pool[index % pool.length]
      end

      def actor_for(bundle, index)
        pool = bundle.users[:manager] + bundle.users[:operator] + bundle.users[:admin] + bundle.users[:owner]
        pool[index % pool.length]
      end

      def historical_cycles_for(org_spec, index, scenario_key)
        return 0 if scenario_key == :lead_pipeline
        return 0 if scenario_key == :quiet_archive

        case org_spec.fetch(:profile)
        when :larger_demo_org
          return 2 if index % 3 == 0
          return 1 if index.even?
        when :small_team
          return 1 if index % 4 == 0
        when :solo_operator
          return 1 if index % 5 == 0
        end

        0
      end

      def customer_status_for(scenario_key)
        case scenario_key
        when :lead_pipeline then "lead"
        when :quiet_archive then "archived"
        else "active"
        end
      end

      def customer_note(org_spec, scenario_key)
        case scenario_key
        when :lead_pipeline
          "Lead-stage #{org_spec.fetch(:business_type)} customer with quote history and a future consult."
        when :quiet_archive
          "Historical archived customer kept for timeline and reporting depth."
        when :signed_policy_then_no_show_with_retained_deposit
          "Signed the booking policy, missed an appointment, and now has documented no-show follow-up."
        when :overdue_invoice_with_follow_up_activity
          "Completed work with an overdue invoice and an active follow-up sequence."
        when :dispute_or_incident_case_with_evidence_timeline
          "Open issue with evidence, messages, and refund notes."
        else
          "Active #{org_spec.fetch(:business_type)} customer with realistic billing and timeline history."
        end
      end

      def service_name(bundle, index, cycle_number)
        bundle.spec.fetch(:service_names)[(index + cycle_number) % bundle.spec.fetch(:service_names).length]
      end

      def ticket_amount(bundle, index, cycle_number, premium: 0)
        points = bundle.spec.fetch(:price_points_cents)
        base = points[(index + cycle_number + premium) % points.length]
        base + (premium * 4_000)
      end

      def reference_number(bundle, index, cycle_number)
        "#{seed_code(bundle)}-JOB-#{format('%03d', index + 1)}-#{cycle_number}"
      end

      def invoice_number(bundle, index, cycle_number)
        "#{seed_code(bundle)}-INV-#{format('%03d', index + 1)}-#{cycle_number}"
      end

      def payment_id(bundle, index, cycle_number)
        "pi_#{bundle.spec.fetch(:workspace_slug).parameterize(separator: '_')}_#{index + 1}_#{cycle_number}"
      end

      def message_id(bundle, index, cycle_number, suffix)
        "msg-#{bundle.spec.fetch(:workspace_slug)}-#{index + 1}-#{cycle_number}-#{suffix}"
      end

      def action_link_token(bundle, index, cycle_number, suffix)
        "#{bundle.spec.fetch(:workspace_slug)}-#{index + 1}-#{cycle_number}-#{suffix}"
      end

      def event_seed(bundle, index, cycle_number, suffix)
        "#{bundle.spec.fetch(:workspace_slug)}-#{index + 1}-#{cycle_number}-#{suffix}"
      end

      def invoice_fields_for(bundle, customer, title, starts_at)
        bundle.invoice_profile.field_definitions_jsonb.map do |field|
          label = field.fetch("label")
          value = case label
          when "Vehicle" then customer.company_name
          when "Service bay" then "Bay #{((starts_at.day % 4) + 1)}"
          when "Advisor", "Artist", "Producer", "Coordinator", "Crew lead", "Tech", "Barber", "Provider"
            actor_for(bundle, starts_at.day).full_name
          when "Property", "Location", "Service address"
            service_location(bundle, customer)
          when "Session block" then starts_at.strftime("%b %-d, %-I:%M %p")
          when "Reference approval", "Aftercare plan", "Materials note"
            "Stored in Dossier"
          when "Shoot type", "Program", "Service", "Session window"
            title
          when "Access code" then format("%04d", (starts_at.day * 17) % 10_000)
          else
            customer.company_name || customer.name
          end

          {
            "label" => label,
            "value" => value
          }
        end
      end

      def service_location(bundle, customer)
        "#{customer.company_name || customer.name} • #{bundle.spec.fetch(:city)}, #{bundle.spec.fetch(:state)}"
      end

      def seed_code(bundle)
        bundle.spec.fetch(:account_slug).delete("-").first(3).upcase
      end

      def testimonial_quote(org_spec)
        case org_spec.fetch(:vertical)
        when "photographer"
          "Every approval felt organized, and the timeline made delivery follow-up effortless."
        when "auto_detailer"
          "Northstar made the deposit, completion, and reschedule trail easy to understand."
        else
          "The team kept everything clear, documented, and easy to approve."
        end
      end

      def register_notable_scenario!(bundle:, anchor:, text:)
        return unless anchor.present? || summary.fetch(:notable_scenarios).length < 12

        summary.fetch(:notable_scenarios) << "#{bundle.spec.fetch(:name)} -> #{text} Find it via Customers, Cases, Invoices, or Policies in `#{bundle.workspace.slug}`."
      end

      def dollar_amount(amount_cents)
        format("$%.2f", amount_cents.to_i / 100.0)
      end
    end
  end
end
