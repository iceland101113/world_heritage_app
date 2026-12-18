require 'rails_helper'

RSpec.describe 'Locale handling', type: :request do
  let(:rails_data) do
    JSON.parse(Nokogiri::HTML(response.body).at_css('#app')['data-railsdata'])
  end

  after { I18n.locale = I18n.default_locale }

  %w[/ /home/index /api_docs/index].each do |path|
    it "renders #{path} with the default locale" do
      get path

      expect(response).to have_http_status(:ok)
      expect(rails_data).to eq('locale_params' => 'en')
    end
  end

  %w[en fr zh-TW].each do |locale|
    it "passes locale=#{locale} to the page" do
      get '/', params: { locale: locale }

      expect(rails_data).to eq('locale_params' => locale)
    end
  end

  it 'remembers the chosen locale for later requests' do
    get '/', params: { locale: 'fr' }
    get '/api_docs/index'

    expect(rails_data).to eq('locale_params' => 'fr')
  end

  it 'keeps the remembered locale when an unsupported locale is given' do
    get '/', params: { locale: 'zh-TW' }
    get '/', params: { locale: 'xx' }

    expect(response).to have_http_status(:ok)
    expect(rails_data).to eq('locale_params' => 'zh-TW')
  end

  it 'falls back to the default locale for an unsupported locale' do
    get '/', params: { locale: 'xx' }

    expect(response).to have_http_status(:ok)
    expect(rails_data).to eq('locale_params' => 'en')
  end

  it 'uses the remembered locale for the internal API' do
    create(:world_heritage)

    get '/', params: { locale: 'fr' }
    get '/api/v1/world_heritages'

    expect(JSON.parse(response.body)['data'].first['name']).to eq('patrimoine test')
  end
end
