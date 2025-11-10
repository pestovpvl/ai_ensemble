class FixApiKeysReference < ActiveRecord::Migration[8.0]
  def up
    remove_foreign_key :api_keys, :providers if foreign_key_exists?(:api_keys, :providers, column: :provider_id)

    if column_exists?(:api_keys, :provider_id)
      rename_column :api_keys, :provider_id, :ai_provider_id
    end

    unless index_exists?(:api_keys, :ai_provider_id)
      add_index :api_keys, :ai_provider_id
    end

    add_foreign_key :api_keys, :ai_providers unless foreign_key_exists?(:api_keys, :ai_providers)
  end

  def down
    remove_foreign_key :api_keys, :ai_providers if foreign_key_exists?(:api_keys, :ai_providers)

    if index_exists?(:api_keys, :ai_provider_id)
      remove_index :api_keys, :ai_provider_id
    end

    if column_exists?(:api_keys, :ai_provider_id)
      rename_column :api_keys, :ai_provider_id, :provider_id
    end

    unless index_exists?(:api_keys, :provider_id)
      add_index :api_keys, :provider_id
    end

    add_foreign_key :api_keys, :providers unless foreign_key_exists?(:api_keys, :providers)
  end
end
