require 'swagger_helper'

RSpec.describe 'api/v1/world_heritages', type: :request do

  path '/api/v1/world_heritages' do

    get('list world_heritages') do
      response(200, 'successful') do
        let!(:world_heritage) { create(:world_heritage) }

        after do |example|
          example.metadata[:response][:content] = {
            'application/json' => {
              example: JSON.parse(response.body, symbolize_names: true)
            }
          }
        end
        run_test!
      end
    end
  end

  path '/api/v1/world_heritages/{id}' do
    parameter name: 'id', in: :path, type: :string, description: 'id'

    get('show world_heritage') do
      response(200, 'successful') do
        let!(:world_heritage) { create(:world_heritage) }
        let(:id) { world_heritage.id }

        after do |example|
          example.metadata[:response][:content] = {
            'application/json' => {
              example: JSON.parse(response.body, symbolize_names: true)
            }
          }
        end
        run_test! do
          expect(JSON.parse(response.body)['unique_number']).to eq(world_heritage.unique_number)
        end
      end

      response(404, 'not found') do
        let(:id) { 0 }

        run_test! do
          expect(JSON.parse(response.body)).to eq('error' => 'Not Found')
        end
      end
    end
  end

  describe 'GET /api/v1/world_heritages content' do
    let(:json) { JSON.parse(response.body) }

    before do
      create(:world_heritage, unique_number: 10, category: 'Cultural', longitude: 151.2, latitude: -33.8)
    end

    it 'returns the fields the frontend uses' do
      get '/api/v1/world_heritages'

      expect(json['data'].first).to eq(
        'name' => 'test heritage',
        'short_description' => 'test short description',
        'country' => 'Australia',
        'region' => 'Asia and the Pacific',
        'longitude' => '151.2',
        'latitude' => '-33.8',
        'unique_number' => 10,
        'category' => 'Cultural'
      )
    end

    {
      'en' => ['test heritage', 'Australia', 'Asia and the Pacific'],
      'fr' => ['patrimoine test', 'Australie', 'Asie et Pacifique'],
      'zh-TW' => ['測試遺產', '澳洲', '亞太地區']
    }.each do |locale, (name, country, region)|
      it "returns #{locale} values when locale=#{locale}" do
        get '/api/v1/world_heritages', params: { locale: locale }

        heritage = json['data'].first
        expect(heritage['name']).to eq(name)
        expect(heritage['country']).to eq(country)
        expect(heritage['region']).to eq(region)
        expect(json['countries']).to eq([{ 'name' => country, 'region' => region }])
        expect(json['regions']).to eq([{ 'name' => region }])
      end
    end

    it 'lists each country and region only once' do
      create(:world_heritage)
      create(:world_heritage, states_name_en: 'France', region_en: 'Europe and North America')

      get '/api/v1/world_heritages'

      expect(json['data'].size).to eq(3)
      expect(json['countries']).to contain_exactly(
        { 'name' => 'Australia', 'region' => 'Asia and the Pacific' },
        { 'name' => 'France', 'region' => 'Europe and North America' }
      )
      expect(json['regions']).to contain_exactly(
        { 'name' => 'Asia and the Pacific' },
        { 'name' => 'Europe and North America' }
      )
    end

    it 'returns empty lists when there are no heritages' do
      WorldHeritage.delete_all

      get '/api/v1/world_heritages'

      expect(json).to eq('data' => [], 'countries' => [], 'regions' => [])
    end
  end
end
