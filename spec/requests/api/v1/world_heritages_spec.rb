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

  describe 'GET /api/v1/world_heritages caching' do
    let(:memory_store) { ActiveSupport::Cache::MemoryStore.new }
    let(:json) { JSON.parse(response.body) }
    let!(:heritage) { create(:world_heritage, unique_number: 10) }

    before { allow(Rails).to receive(:cache).and_return(memory_store) }

    def heritage_queries
      queries = []
      callback = lambda do |*, payload|
        queries << payload[:sql] if payload[:sql].include?('world_heritages') && payload[:name] != 'SCHEMA'
      end
      ActiveSupport::Notifications.subscribed(callback, 'sql.active_record') { yield }
      queries
    end

    it 'returns the same body for every locale as the uncached response' do
      %w[en fr zh-TW].each do |locale|
        uncached = with_null_cache { get('/api/v1/world_heritages', params: { locale: locale }) && response.body }
        get '/api/v1/world_heritages', params: { locale: locale }
        first_cached = response.body
        get '/api/v1/world_heritages', params: { locale: locale }

        expect(JSON.parse(first_cached)).to eq(JSON.parse(uncached))
        expect(JSON.parse(response.body)).to eq(JSON.parse(uncached))
      end
    end

    it 'only runs the version query once the response is cached' do
      first = heritage_queries { get '/api/v1/world_heritages' }
      second = heritage_queries { get '/api/v1/world_heritages' }

      expect(first.size).to eq(2)
      expect(second.size).to eq(1)
      expect(second.first).to match(/count\(\*\).*max\(updated_at\)/i)
    end

    it 'rebuilds the cached response when the data changes' do
      get '/api/v1/world_heritages'
      heritage.update!(name_en: 'renamed heritage')
      get '/api/v1/world_heritages'

      expect(json['data'].first['name']).to eq('renamed heritage')
    end

    it 'sends a private, revalidated ETag' do
      get '/api/v1/world_heritages'

      expect(response).to have_http_status(:ok)
      expect(response.headers['ETag']).to be_present
      expect(response.headers['Cache-Control']).to include('private', 'no-cache')
      expect(response.headers['Cache-Control']).not_to include('public')
    end

    it 'returns 304 without a body when the ETag still matches' do
      get '/api/v1/world_heritages'
      etag = response.headers['ETag']

      queries = heritage_queries { get '/api/v1/world_heritages', headers: { 'If-None-Match' => etag } }

      expect(response).to have_http_status(:not_modified)
      expect(response.body).to be_empty
      expect(queries.size).to eq(1)
    end

    it 'returns 200 with a new ETag after updated_at changes' do
      get '/api/v1/world_heritages'
      etag = response.headers['ETag']

      heritage.touch
      get '/api/v1/world_heritages', headers: { 'If-None-Match' => etag }

      expect(response).to have_http_status(:ok)
      expect(response.headers['ETag']).not_to eq(etag)
      expect(json['data'].size).to eq(1)
    end

    it 'returns 200 with a new ETag after a heritage is deleted' do
      create(:world_heritage)
      get '/api/v1/world_heritages'
      etag = response.headers['ETag']

      heritage.destroy!
      get '/api/v1/world_heritages', headers: { 'If-None-Match' => etag }

      expect(response).to have_http_status(:ok)
      expect(response.headers['ETag']).not_to eq(etag)
      expect(json['data'].size).to eq(1)
    end

    it 'uses a different response and ETag per locale' do
      get '/api/v1/world_heritages', params: { locale: 'en' }
      en_etag = response.headers['ETag']

      get '/api/v1/world_heritages', params: { locale: 'zh-TW' }, headers: { 'If-None-Match' => en_etag }

      expect(response).to have_http_status(:ok)
      expect(response.headers['ETag']).not_to eq(en_etag)
      expect(json['data'].first['name']).to eq('測試遺產')

      get '/api/v1/world_heritages', params: { locale: 'fr' }
      expect(JSON.parse(response.body)['data'].first['name']).to eq('patrimoine test')
    end

    def with_null_cache
      allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::NullStore.new)
      yield
    ensure
      allow(Rails).to receive(:cache).and_return(memory_store)
    end
  end
end
