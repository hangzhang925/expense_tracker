module Api
  class LedgersController < BaseController
    before_action :require_current_ledger!, only: [ :show, :update, :destroy, :default ]
    before_action :require_current_ledger_owner!, only: [ :update, :destroy ]

    def index
      memberships = current_user.active_ledger_memberships.default_first
      render json: {
        ledgers: memberships.map { |membership| ledger_payload(membership.ledger, membership:) },
        default_ledger_id: current_user.default_ledger&.id
      }
    end

    def show
      render json: { ledger: ledger_payload(current_ledger, membership: current_membership) }
    end

    def create
      ledger = current_user.owned_ledgers.create!(ledger_params.merge(status: SoftDeletable::STATUS_ACTIVE))
      membership = ledger.create_owner_membership!
      render json: { ledger: ledger_payload(ledger, membership:) }, status: :created
    end

    def validate_name
      name = params[:name].to_s.strip
      exclude_id = params[:exclude_id].presence

      if name.blank?
        return render json: { available: false, message: "Required" }
      end

      scope = current_user.owned_ledgers.active.where(name:)
      scope = scope.where.not(id: exclude_id) if exclude_id
      available = !scope.exists?

      render json: {
        available:,
        message: available ? "Available" : "Already used"
      }
    end

    def update
      current_ledger.update!(ledger_params)
      render json: { ledger: ledger_payload(current_ledger, membership: current_membership.reload) }
    end

    def destroy
      current_ledger.soft_delete!
      current_user.ensure_default_membership!
      head :no_content
    end

    def default
      LedgerMembership.set_default!(user: current_user, ledger: current_ledger)
      render json: {
        ledger: ledger_payload(current_ledger, membership: current_membership.reload),
        default_ledger_id: current_ledger.id
      }
    end

    private

    def ledger_params
      params.require(:ledger).permit(:name)
    end
  end
end
