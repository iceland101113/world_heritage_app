class WorldHeritage < ApplicationRecord
  # Caps the public API's per_page param so one request cannot pull the whole table.
  max_paginates_per 100
end
