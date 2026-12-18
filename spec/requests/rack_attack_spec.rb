require 'rails_helper'

RSpec.describe 'Rate limiting', type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:limit) { 1000 }
  let(:path) { '/public/api/v1/heritages' }

  # The test environment uses :null_store, which never counts requests.
  around do |example|
    original_store = Rack::Attack.cache.store
    Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new
    # Start of a 5-minute window, so the counter cannot roll over mid-test.
    travel_to(Time.zone.at((Time.now.to_i / 300) * 300 + 1)) { example.run }
  ensure
    Rack::Attack.cache.store = original_store
  end

  def request_from(ip)
    get path, headers: { 'REMOTE_ADDR' => ip }
    response
  end

  it 'allows 1000 requests per IP in 5 minutes, then returns 429' do
    statuses = Array.new(limit) { request_from('1.2.3.4').status }
    expect(statuses.uniq).to eq([200])

    expect(request_from('1.2.3.4')).to have_http_status(:too_many_requests)
  end

  it 'counts each IP separately' do
    limit.times { request_from('1.2.3.4') }

    expect(request_from('1.2.3.4')).to have_http_status(:too_many_requests)
    expect(request_from('5.6.7.8')).to have_http_status(:ok)
  end

  it 'allows requests again once the 5-minute window has passed' do
    limit.times { request_from('1.2.3.4') }
    expect(request_from('1.2.3.4')).to have_http_status(:too_many_requests)

    travel 5.minutes

    expect(request_from('1.2.3.4')).to have_http_status(:ok)
  end
end
