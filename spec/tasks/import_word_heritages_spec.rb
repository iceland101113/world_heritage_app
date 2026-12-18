require 'rails_helper'
require 'rake'

RSpec.describe 'import_word_heritages:v2_run' do
  let(:task) { Rake::Task['import_word_heritages:v2_run'] }
  let(:fixture) { Rails.root.join('spec/fixtures/files/world_heritages_list_v2.csv') }

  before(:all) { Rails.application.load_tasks unless Rake::Task.task_defined?('import_word_heritages:v2_run') }

  # The task reads world_heritages_list_v2.csv from the current directory.
  # Returns what the task printed.
  def run_import
    Dir.mktmpdir do |dir|
      FileUtils.cp(fixture, File.join(dir, 'world_heritages_list_v2.csv'))
      Dir.chdir(dir) do
        original_stdout = $stdout
        $stdout = StringIO.new
        task.reenable
        task.invoke
        $stdout.string
      ensure
        $stdout = original_stdout
      end
    end
  end

  it 'imports every valid row with all columns mapped' do
    expect(run_import).to include('w 154 finished', 'w 83 finished')

    reef = WorldHeritage.find_by!(unique_number: 154)
    expect(reef).to have_attributes(
      name_en: 'Great Barrier Reef',
      name_fr: 'Grande Barrière',
      name_zh: '大堡礁',
      short_description_en: "The world's largest reef.",
      short_description_zh: '世界最大的珊瑚礁。',
      justification_en: 'Outstanding example.',
      justification_fr: 'Exemple exceptionnel.',
      date_inscribed: 1981,
      danger: 0,
      longitude: BigDecimal('145.9333333'),
      latitude: BigDecimal('-16.7833333'),
      area_hectares: BigDecimal('34870000'),
      criteria_txt: '(vii)(viii)(ix)(x)',
      category: 'Natural',
      states_name_en: 'Australia',
      states_name_fr: 'Australie',
      states_name_zh: '澳洲',
      region_en: 'Asia and the Pacific',
      region_fr: 'Asie et Pacifique',
      region_zh: '亞太地區'
    )
    versailles = WorldHeritage.find_by!(unique_number: 83)
    expect(versailles.secondary_dates).to eq(2007)
    expect(versailles.justification_en).to be_nil
  end

  it 'logs a bad row and carries on with the rest' do
    expect(run_import).to match(/w 99999999999 failed for/)

    expect(WorldHeritage.pluck(:unique_number)).to contain_exactly(154, 83)
  end

  it 'replaces existing records' do
    create(:world_heritage, unique_number: 1)

    run_import

    expect(WorldHeritage.where(unique_number: 1)).to be_empty
    expect(WorldHeritage.count).to eq(2)
  end
end
