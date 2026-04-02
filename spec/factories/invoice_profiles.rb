FactoryBot.define do
  factory :invoice_profile do
    association :workspace
    company_name { "Northline Studio" }
    company_email { "billing@example.com" }
    company_phone { "312-555-0199" }
    company_address { "401 W Huron St\nChicago, IL 60654" }
    default_message { "Thank you for the opportunity to work together." }
    default_terms { "Payment is due on the invoice due date unless otherwise agreed in writing." }
    field_definitions_jsonb do
      [
        { "label" => "Service window" },
        { "label" => "Purchase order" }
      ]
    end
  end
end
