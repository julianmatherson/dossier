module DossierSeeds
  module Helpers
    module TimeHelpers
      MONTH_OFFSETS = [
        11, 10, 10, 9, 9, 8, 8, 7, 7, 6, 6, 5,
        5, 4, 4, 3, 3, 2, 2, 1, 1, 1, 0, 0, 0
      ].freeze
      DAY_SLOTS = [ 2, 4, 7, 9, 12, 15, 18, 21, 24, 26 ].freeze
      DURATION_BY_SCENARIO = {
        healthy_repeat_client_journey: 3.hours,
        new_lead_to_booked_to_paid: 2.hours,
        signed_policy_then_no_show_with_retained_deposit: 90.minutes,
        paid_invoice_then_testimonial_request_then_completed_testimonial: 2.hours,
        overdue_invoice_with_follow_up_activity: 2.hours,
        cancelled_appointment_and_reschedule_flow: 90.minutes,
        dispute_or_incident_case_with_evidence_timeline: 2.hours,
        quiet_archive: 2.hours,
        lead_pipeline: 45.minutes
      }.freeze

      private

      def historical_time(org_spec:, index:, cycle:, slot: 0, hour_offset: 0)
        zone = ActiveSupport::TimeZone[org_spec.fetch(:time_zone)] || Time.zone
        months_back = MONTH_OFFSETS[(index + (cycle * 5) + org_spec.fetch(:calendar_offset, 0) + slot) % MONTH_OFFSETS.length]
        month_start = Date.current.beginning_of_month << months_back
        day = DAY_SLOTS[(index * 3 + cycle + slot) % DAY_SLOTS.length]
        base_date = Date.new(month_start.year, month_start.month, [ day, month_start.end_of_month.day ].min)
        business_date = normalize_business_day(base_date, org_spec.fetch(:business_days))
        hour = org_spec.fetch(:hour_slots)[(index + cycle + slot) % org_spec.fetch(:hour_slots).length] + hour_offset
        minute = (index + cycle + slot).odd? ? 30 : 0

        zone.local(business_date.year, business_date.month, business_date.day, hour, minute)
      end

      def recent_time(org_spec:, index:, days_ago:, slot: 0, hour_offset: 0)
        zone = ActiveSupport::TimeZone[org_spec.fetch(:time_zone)] || Time.zone
        base_date = Date.current - days_ago
        business_date = normalize_business_day(base_date, org_spec.fetch(:business_days), direction: :backward)
        hour = org_spec.fetch(:hour_slots)[(index + slot + org_spec.fetch(:calendar_offset, 0)) % org_spec.fetch(:hour_slots).length] + hour_offset
        minute = (index + slot).odd? ? 30 : 0

        zone.local(business_date.year, business_date.month, business_date.day, hour, minute)
      end

      def future_time(org_spec:, index:, days_ahead:, slot: 0, hour_offset: 0)
        zone = ActiveSupport::TimeZone[org_spec.fetch(:time_zone)] || Time.zone
        base_date = Date.current + days_ahead
        business_date = normalize_business_day(base_date, org_spec.fetch(:business_days))
        hour = org_spec.fetch(:hour_slots)[(index + slot + org_spec.fetch(:calendar_offset, 0)) % org_spec.fetch(:hour_slots).length] + hour_offset
        minute = (index + slot).even? ? 0 : 30

        zone.local(business_date.year, business_date.month, business_date.day, hour, minute)
      end

      def normalize_business_day(date, allowed_days, direction: :forward)
        current_date = date
        7.times do
          return current_date if allowed_days.include?(current_date.wday)

          current_date += direction == :backward ? -1.day : 1.day
        end
        current_date
      end

      def duration_for(scenario_key, offset: 0)
        DURATION_BY_SCENARIO.fetch(scenario_key) + (offset * 15.minutes)
      end

      def due_date_for(time, days_after:)
        (time.to_date + days_after)
      end
    end
  end
end
