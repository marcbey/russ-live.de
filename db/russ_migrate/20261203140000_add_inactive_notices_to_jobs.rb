class AddInactiveNoticesToJobs < ActiveRecord::Migration[8.1]
  def change
    add_column :jobs, :inactive_notice, :string
    add_column :jobs, :inactive_notice_en, :string
  end
end
