FactoryBot.define do
  factory :world_heritage do
    sequence(:unique_number) { |n| n }
    name_en { "test heritage" }
    name_fr { "patrimoine test" }
    name_zh { "測試遺產" }
    short_description_en { "test short description" }
    short_description_fr { "courte description test" }
    short_description_zh { "測試簡介" }
    states_name_en { "Australia" }
    states_name_fr { "Australie" }
    states_name_zh { "澳洲" }
    region_en { "Asia and the Pacific" }
    region_fr { "Asie et Pacifique" }
    region_zh { "亞太地區" }
    category { "Natural" }
    date_inscribed { 1981 }
    longitude { 0 }
    latitude { 0 }
  end
end
