module Api
  class LedgerMembersController < BaseController
    before_action :require_current_ledger!
    before_action :require_current_ledger_owner!

    def index
      members = current_ledger.all_ledger_memberships.active.includes(:user).order(created_at: :asc)
      render json: { members: members.map { |membership| membership_payload(membership) } }
    end

    def create
      user = find_target_user!
      membership = current_ledger.all_ledger_memberships.find_or_initialize_by(user:)
      membership.role = membership.role.presence || "member"
      membership.status = SoftDeletable::STATUS_ACTIVE
      membership.is_default = false if membership.new_record?
      membership.save!

      render json: { member: membership_payload(membership) }, status: :created
    end

    def destroy
      membership = current_ledger.all_ledger_memberships.active.find_by!(user_id: params[:id])
      if membership.owner? || current_ledger.owner_user_id == membership.user_id
        return render_error("Owner cannot be removed from the ledger", :unprocessable_entity)
      end

      membership.soft_delete!
      head :no_content
    end

    private

    def find_target_user!
      if params[:user_id].present?
        User.active.find(params[:user_id])
      else
        User.active.find_by!(email: params.require(:email).to_s.strip.downcase)
      end
    end

    def membership_payload(membership)
      {
        id: membership.user.id,
        user_id: membership.user.id,
        email: membership.user.email,
        name: membership.user.name,
        role: membership.role,
        is_default: membership.is_default
      }
    end
  end
end
