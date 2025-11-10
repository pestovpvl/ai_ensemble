class CreateAiProviders < ActiveRecord::Migration[8.0]
  def change
    create_table :ai_providers do |t|
      t.string :name
      t.string :api_endpoint
      t.string :model_identifier
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
  end
end
