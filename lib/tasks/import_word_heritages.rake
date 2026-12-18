require 'csv'

namespace :import_word_heritages do
  desc 'Import heritages from world_heritages_list_v2.csv'
  task :v2_run => :environment do
    path = Pathname.new('world_heritages_list_v2.csv').expand_path

    ::WorldHeritage.destroy_all
    CSV.read(path.to_s, col_sep: ',', headers: true, encoding: 'utf-8').each do |row|
    # puts row['name_fr']
      word_heritage = ::WorldHeritage.new(
        unique_number: row['unique_number'],
        name_en: row['name_en'],
        name_fr: row['name_fr'],
        name_zh: row['name_zh'],
        short_description_en: row['short_description_en'],
        short_description_fr: row['short_description_fr'],
        short_description_zh: row['short_description_zh'],
        justification_en: row['justification_en'] ? row['justification_en'] : nil,
        justification_fr: row['justification_fr'] ? row['justification_fr'] : nil,
        date_inscribed: row['date_inscribed'],
        secondary_dates: row['secondary_dates'],
        danger: row['danger'],
        longitude: row['longitude'],
        latitude: row['latitude'],
        area_hectares: row['area_hectares'],
        criteria_txt: row['criteria_txt'],
        category: row['category'],
        states_name_en: row['states_name_en'],
        states_name_fr: row['states_name_fr'],
        states_name_zh: row['states_name_zh'],
        region_en: row['region_en'],
        region_fr: row['region_fr'],
        region_zh: row['region_zh']
      )

      word_heritage.save!
      puts "w #{word_heritage.unique_number} finished"
    rescue => e
      puts "w #{row["unique_number"]} failed for #{e}"
    end
  end
end
