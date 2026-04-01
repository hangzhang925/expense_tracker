require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "owner cannot have duplicate active ledger names" do
    user = create_user_with_ledger(email: "owner-ledger@example.com", name: "Owner Ledger")

    user.owned_ledgers.create!(name: "Travel Fund", status: SoftDeletable::STATUS_ACTIVE).create_owner_membership!

    duplicate = user.owned_ledgers.new(name: "Travel Fund", status: SoftDeletable::STATUS_ACTIVE)

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:name], "has already been taken for this owner"
  end

  test "same owner can reuse ledger name after soft delete" do
    user = create_user_with_ledger(email: "owner-ledger-2@example.com", name: "Owner Ledger 2")

    ledger = user.owned_ledgers.create!(name: "Archive Me", status: SoftDeletable::STATUS_ACTIVE)
    ledger.create_owner_membership!
    ledger.soft_delete!

    replacement = user.owned_ledgers.new(name: "Archive Me", status: SoftDeletable::STATUS_ACTIVE)

    assert replacement.valid?
  end

  test "active ledger memberships ignore deleted ledgers" do
    user = create_user_with_ledger(email: "owner-ledger-3@example.com", name: "Owner Ledger 3")

    archived = user.owned_ledgers.create!(name: "Archived Ledger", status: SoftDeletable::STATUS_ACTIVE)
    archived_membership = archived.create_owner_membership!
    archived.soft_delete!

    active_membership_ids = user.active_ledger_memberships.pluck(:id)

    assert_not_includes active_membership_ids, archived_membership.id
    assert_equal user.default_ledger.id, user.active_ledger_memberships.find_by(is_default: true)&.ledger_id
  end
end
