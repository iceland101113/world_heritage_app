require 'swagger_helper'

RSpec.describe 'public/api/v1/heritages', type: :request do
  let(:json) { JSON.parse(response.body) }

  path '/public/api/v1/heritages' do
    get('list heritages') do
      produces 'application/json'
      parameter name: :page, in: :query, type: :integer, required: false, description: 'page number (default 1)'
      parameter name: :per_page, in: :query, type: :integer, required: false, description: 'results per page (default 25, max 100)'
      parameter name: :category, in: :query, type: :string, required: false, description: 'Cultural, Natural or Mixed'
      parameter name: :date_inscribed, in: :query, type: :integer, required: false, description: 'year inscribed'
      parameter name: :states_name_en, in: :query, type: :string, required: false, description: 'country name in English'
      parameter name: :region_en, in: :query, type: :string, required: false, description: 'region name in English'

      response(200, 'successful') do
        let!(:world_heritage) { create(:world_heritage) }

        after do |example|
          example.metadata[:response][:content] = {
            'application/json' => {
              example: JSON.parse(response.body, symbolize_names: true)
            }
          }
        end
        run_test! do
          expect(json.keys).to contain_exactly('total_pages', 'current_page', 'data')
          expect(json['data'].map { |h| h['id'] }).to eq([world_heritage.id])
        end
      end
    end
  end

  path '/public/api/v1/heritages/{id}' do
    parameter name: 'id', in: :path, type: :string, description: 'id'

    get('show heritage') do
      produces 'application/json'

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
          expect(json['id']).to eq(world_heritage.id)
          expect(json['name_en']).to eq('test heritage')
        end
      end

      response(404, 'not found') do
        let(:id) { 0 }

        run_test! do
          expect(json).to eq('error' => 'Not Found')
        end
      end
    end
  end

  describe 'GET /public/api/v1/heritages pagination' do
    before { create_list(:world_heritage, 30) }

    it 'defaults to page 1 with 25 results' do
      get '/public/api/v1/heritages'

      expect(json['current_page']).to eq(1)
      expect(json['total_pages']).to eq(2)
      expect(json['data'].size).to eq(25)
    end

    it 'returns the requested page and page size' do
      get '/public/api/v1/heritages', params: { page: 3, per_page: 10 }

      expect(json['current_page']).to eq(3)
      expect(json['total_pages']).to eq(3)
      expect(json['data'].size).to eq(10)
    end

    it 'returns an empty page past the end' do
      get '/public/api/v1/heritages', params: { page: 5 }

      expect(json['current_page']).to eq(5)
      expect(json['data']).to eq([])
    end

    it 'caps per_page at 100' do
      create_list(:world_heritage, 80)

      get '/public/api/v1/heritages', params: { per_page: 1000 }

      expect(json['data'].size).to eq(100)
      expect(json['total_pages']).to eq(2)
    end
  end

  describe 'GET /public/api/v1/heritages filters' do
    let!(:sydney) do
      create(:world_heritage, category: 'Cultural', date_inscribed: 2007,
                              states_name_en: 'Australia', region_en: 'Asia and the Pacific')
    end
    let!(:reef) do
      create(:world_heritage, category: 'Natural', date_inscribed: 1981,
                              states_name_en: 'Australia', region_en: 'Asia and the Pacific')
    end
    let!(:versailles) do
      create(:world_heritage, category: 'Cultural', date_inscribed: 1979,
                              states_name_en: 'France', region_en: 'Europe and North America')
    end

    def ids_for(params)
      get '/public/api/v1/heritages', params: params
      json['data'].map { |h| h['id'] }
    end

    it 'filters by category' do
      expect(ids_for(category: 'Cultural')).to contain_exactly(sydney.id, versailles.id)
    end

    it 'filters by date_inscribed' do
      expect(ids_for(date_inscribed: 1981)).to contain_exactly(reef.id)
    end

    it 'filters by states_name_en' do
      expect(ids_for(states_name_en: 'Australia')).to contain_exactly(sydney.id, reef.id)
    end

    it 'filters by region_en' do
      expect(ids_for(region_en: 'Europe and North America')).to contain_exactly(versailles.id)
    end

    it 'combines filters' do
      expect(ids_for(category: 'Cultural', states_name_en: 'Australia')).to contain_exactly(sydney.id)
    end

    it 'returns nothing when no heritage matches' do
      expect(ids_for(category: 'Mixed')).to eq([])
    end

    it 'ignores parameters that are not on the allowed list' do
      expect(ids_for(name_en: 'nothing matches this')).to contain_exactly(sydney.id, reef.id, versailles.id)
    end
  end
end
