class HomeController < ApplicationController
  FEATURES = {
    core: {
      title: "Core",
      headline: "A clean operational record for every customer promise.",
      body: "Dossier keeps structured evidence for approvals, payments, fulfillment, disputes, and follow-up in one place.",
      bullets: [
        "Customer, job, appointment, invoice, and payment records stay linked in one timeline.",
        "Structured events are append-only so teams can prove what happened without digging through inboxes.",
        "Printable evidence packets turn dispute prep into a repeatable workflow."
      ]
    },
    protect: {
      title: "Protect",
      headline: "Reduce no-shows, scope creep, and refund confusion before they cost you.",
      body: "Signed action links and policy acknowledgments give small teams a defensible operational record.",
      bullets: [
        "Collect deposits, confirmations, and acknowledgments from one signed link.",
        "Attach policy templates directly to appointments and work records.",
        "Turn no-show and late-change edge cases into clear timelines instead of memory."
      ]
    },
    recover: {
      title: "Recover",
      headline: "Surface failed payments and overdue invoices before they go dark.",
      body: "Recovery queues and payment attempts give operators a clear place to work the money problems.",
      bullets: [
        "Track failed payments, retries, and overdue sequences in one queue.",
        "See which accounts are at risk without opening five different tools.",
        "Leave room for Stripe and messaging providers without rewriting the core model."
      ]
    },
    grow: {
      title: "Grow",
      headline: "Capture testimonials while the work is still fresh.",
      body: "Request, review, and store customer proof that can later be reused in marketing or case defense.",
      bullets: [
        "Send a testimonial request from the same workspace that completed the job.",
        "Store text or video submissions with permission state and tags.",
        "Turn fulfilled work into reusable trust assets."
      ]
    }
  }.freeze

  PRICING = [
    { name: "Starter", price: "$79", audience: "Owner-operators proving approvals and payments", note: "Core timeline, action links, testimonial capture" },
    { name: "Protect", price: "$149", audience: "Service businesses enforcing deposits and policies", note: "Adds policy templates, recovery queue, evidence exports" },
    { name: "Scale", price: "$249", audience: "Teams with multiple operators and higher dispute volume", note: "Adds role controls, queue visibility, and integration readiness" }
  ].freeze

  def index
    @features = FEATURES
  end

  def pricing
    @plans = PRICING
  end

  def feature
    @feature_key = params[:slug].to_s.tr("-", "_").to_sym
    @feature = FEATURES[@feature_key]
    raise ActiveRecord::RecordNotFound unless @feature
  end
end
