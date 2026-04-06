class HomeController < ApplicationController
  FEATURES = {
    proof_vault: {
      title: "Proof Vault",
      label: "Receipts to signed terms",
      headline: "Keep every receipt, screenshot, photo, file, and signed term in one place.",
      body: "Dossier gives you one clean home for the evidence that usually gets scattered across texts, email, cloud drives, camera rolls, and payment apps.",
      bullets: [
        "Save invoices, deposits, before-and-after photos, approvals, signed policies, and client messages beside the same job.",
        "Pull up the exact receipt, screenshot, or file you need without digging through old threads.",
        "Store proof before things get weird instead of rebuilding the story after the fact."
      ]
    },
    client_timeline: {
      title: "Client Timeline",
      label: "One story in order",
      headline: "Turn scattered client activity into a timeline you can actually use.",
      body: "Every estimate, approval, deposit, appointment, delivery, follow-up, and dispute note lands in order so the story is obvious under pressure.",
      bullets: [
        "Keep the promise, the work, and the money trail attached to the same record.",
        "See what was agreed to, what changed, and what happened next without relying on memory.",
        "Show a client, bank, or teammate a clean timeline instead of a pile of disconnected proof."
      ]
    },
    protection_tools: {
      title: "Protection Tools",
      label: "Deposits and policies",
      headline: "Back up deposits, no-shows, scope changes, and cancellations before they cost you.",
      body: "Policies, confirmations, and signed approvals stay tied to the exact work they protect so you are not left proving the basics by hand.",
      bullets: [
        "Send deposit terms, cancellation windows, and approval requests from the same record.",
        "Keep signed acknowledgments and proof of delivery attached to the job, invoice, or appointment.",
        "Make your business look organized and serious before a dispute starts."
      ]
    },
    recovery_tools: {
      title: "Recovery Tools",
      label: "Stay on the money",
      headline: "Stay ready when a card fails, an invoice goes late, or a client disputes the charge.",
      body: "Recovery notes, follow-ups, payment attempts, and evidence exports live in the same record as the original work, which means less chaos when money gets tight.",
      bullets: [
        "Track overdue follow-ups and payment issues without spinning up a second system.",
        "Build dispute-ready packets from the timeline and proof you already captured.",
        "Protect income without turning yourself into a legal clerk."
      ]
    }
  }.freeze

  AUDIENCE_SEGMENTS = [
    "Freelancers",
    "Photographers",
    "Contractors",
    "Cleaners",
    "Barbers",
    "Coaches",
    "Landlords",
    "Small agencies",
    "Resellers",
    "Mobile services"
  ].freeze

  PROOF_EXAMPLES = [
    "Deposit receipts",
    "Screenshots and texts",
    "Signed policies",
    "Before-and-after photos",
    "Invoices and approvals",
    "Delivery notes"
  ].freeze

  USE_CASES = [
    {
      title: "Freelancers proving delivered work",
      body: "Keep the estimate, approval, delivered files, revision trail, and payment record in one place when a client suddenly forgets what was done."
    },
    {
      title: "Service providers defending deposits",
      body: "Show the booking details, signed terms, reminder history, and cancellation policy when someone asks for the money back after the slot is gone."
    },
    {
      title: "Small businesses fighting chargebacks",
      body: "Pull a clean record of the sale, messages, proof of delivery, and timeline instead of scrambling after the dispute notice lands."
    },
    {
      title: "Contractors documenting scope changes",
      body: "Track approvals, added work, material receipts, progress photos, and signoff so the final invoice is backed up by the actual record."
    },
    {
      title: "Appointment businesses enforcing no-show rules",
      body: "Keep booking confirmations, reminder sends, policy acknowledgments, and payment status visible when a client misses the appointment."
    },
    {
      title: "Sellers organizing evidence for claims",
      body: "Store order details, shipping proof, customer messages, and case notes together so claims do not turn into guesswork."
    }
  ].freeze

  FAQS = [
    {
      question: "What kind of businesses is Dossier for?",
      answer: "Dossier is built for freelancers, solo operators, side hustles, and small businesses that need a cleaner way to prove what was agreed to, what was delivered, and what got paid."
    },
    {
      question: "Does this help with chargebacks?",
      answer: "Yes. Dossier keeps the receipts, screenshots, approvals, messages, and timeline in one place so you can respond with a cleaner record when a payment gets disputed."
    },
    {
      question: "Can I store screenshots, receipts, and signed approvals?",
      answer: "Yes. Proof Vault is built for the real mix of files and evidence people actually rely on: screenshots, receipts, photos, signed terms, invoices, messages, and follow-up notes."
    },
    {
      question: "Can I use it for deposits and cancellations?",
      answer: "Yes. Dossier is designed to keep deposit terms, cancellation windows, confirmations, and acknowledgments tied to the underlying work so you are not reconstructing the basics later."
    },
    {
      question: "Do I need a team to use it?",
      answer: "No. The Solo plan is made for one-person businesses, and the workflow still feels clean if you are the only one running the record."
    },
    {
      question: "What happens if a client disputes payment?",
      answer: "Open the client record, review the timeline, pull the supporting proof, and export the evidence packet you need. Dossier helps you stay organized when the story changes."
    }
  ].freeze

  PRICING = [
    {
      name: "Solo",
      price: "$29/mo",
      audience: "Freelancers and side hustles",
      description: "Start with a clean proof record for every client, project, or appointment.",
      badge: "Good for one-person shops",
      highlights: [
        "Proof Vault for receipts, screenshots, photos, and signed approvals",
        "Client Timeline for estimates, deposits, delivery, and follow-up",
        "Basic recovery tracking and payment reminders",
        "One user with room to look instantly more organized"
      ]
    },
    {
      name: "Pro",
      price: "$99/mo",
      audience: "Serious small businesses",
      description: "Best for operators who handle deposits, handoffs, or disputes every month.",
      badge: "Most popular",
      featured: true,
      highlights: [
        "Everything in Solo",
        "Protection tools for deposits, cancellations, no-shows, and scope approvals",
        "Dispute-ready exports and stronger recovery workflow",
        "Shared visibility for the people who touch the same client record"
      ]
    },
    {
      name: "Team",
      price: "$299/mo",
      audience: "Teams and multi-user operations",
      description: "For shops, agencies, and service teams that need a tighter record across multiple operators.",
      badge: "For higher volume",
      highlights: [
        "Everything in Pro",
        "Advanced roles and shared queue visibility",
        "Clearer accountability across multiple operators",
        "Higher limits with onboarding help for heavier workflows"
      ]
    }
  ].freeze

  COMPARISON_ROWS = [
    { label: "Proof Vault", values: [ "Included", "Included", "Included" ] },
    { label: "Client Timeline", values: [ "Included", "Included", "Included" ] },
    { label: "Deposits, cancellations, and signed approvals", values: [ "Basic", "Advanced", "Advanced" ] },
    { label: "Payment reminders and recovery tracking", values: [ "Basic", "Included", "Included" ] },
    { label: "Dispute-ready exports", values: [ "Basic", "Included", "Included" ] },
    { label: "Users", values: [ "1", "Up to 5", "Multi-user" ] }
  ].freeze

  PLAN_INCLUSIONS = [
    "Workspace-scoped client records",
    "Receipts, screenshots, photos, and file storage",
    "Visible payment and approval history",
    "Clean support without hidden-fee energy"
  ].freeze

  RECOVERY_ADD_ON = {
    title: "Optional recovery-aligned pricing",
    body: "If your business is collections-heavy and you want a lower base with a capped success fee, Dossier can support that as an add-on conversation. The standard plans stay simple on purpose."
  }.freeze

  def index
    load_marketing_collections
  end

  def pricing
    load_marketing_collections
  end

  def feature
    @feature_key = params[:slug].to_s.tr("-", "_").to_sym
    @feature = FEATURES[@feature_key]
    raise ActiveRecord::RecordNotFound unless @feature
  end

  private

  def load_marketing_collections
    @features = FEATURES
    @audience_segments = AUDIENCE_SEGMENTS
    @proof_examples = PROOF_EXAMPLES
    @use_cases = USE_CASES
    @faqs = FAQS
    @plans = PRICING
    @comparison_rows = COMPARISON_ROWS
    @plan_inclusions = PLAN_INCLUSIONS
    @recovery_add_on = RECOVERY_ADD_ON
  end
end
