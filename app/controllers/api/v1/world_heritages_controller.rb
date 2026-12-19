module Api
  module V1
    class WorldHeritagesController < ApplicationController
      rescue_from ActiveRecord::RecordNotFound do
        render json: { error: 'Not Found' }, status: :not_found
      end

      def index
        version = data_version
        # private: the response sets the locale session cookie, so shared caches must not store it.
        # no-cache: browsers keep it but revalidate with If-None-Match every time (304 when unchanged).
        return unless stale?(etag: ['world_heritages', I18n.locale, version],
                             cache_control: { no_cache: true, extras: ['private'] })

        body = Rails.cache.fetch(['api/v1/world_heritages', I18n.locale, version]) do
          index_payload.to_json
        end
        render json: body
      end

      def show
        render json: WorldHeritage.find(params[:id])
      end

      # def create
      #   render json: WorldHeritage.create(world_heritage_params)
      # end

      # def update
      #   WorldHeritage.find(params[:id]).update(world_heritage_params)
      #   render json: WorldHeritage.find(params[:id])
      # end

      # def destroy
      #   render json: WorldHeritage.find(params[:id]).destroy
      # end

      private

      # Changes whenever rows are added, removed or updated (e.g. after
      # `import_word_heritages:v2_run`), so cache entries and ETags never go stale.
      def data_version
        count, max_updated_at = WorldHeritage.pick(Arel.sql('count(*)'), Arel.sql('max(updated_at)'))
        "#{count}-#{max_updated_at&.utc&.to_fs(:usec)}"
      end

      def index_payload
        i18n_locale = I18n.locale == :'zh-TW' ? 'zh' : I18n.locale.to_s
        world_heritages = WorldHeritage.all.map do |world_heritage|
          {
            name: world_heritage.send("name_#{i18n_locale}"),
            short_description: world_heritage.send("short_description_#{i18n_locale}"),
            country: world_heritage.send("states_name_#{i18n_locale}"),
            region: world_heritage.send("region_#{i18n_locale}"),
            longitude: world_heritage.longitude,
            latitude: world_heritage.latitude,
            unique_number: world_heritage.unique_number,
            category: world_heritage.category,
          }
        end
        countries = world_heritages.map { |item| { name: item[:country], region: item[:region] } }.uniq
        regions = world_heritages.map { |item| { name: item[:region] } }.uniq
        { data: world_heritages.as_json, countries: countries, regions: regions }
      end

      # def world_heritage_params
      #   params.require(:world_heritage).permit(:name, :description, :image_url, :country_id)
      # end
    end
  end
end
