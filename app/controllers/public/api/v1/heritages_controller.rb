module Public
  module Api
    module V1
      class HeritagesController < ApplicationController
        rescue_from ActiveRecord::RecordNotFound do
          render json: { error: 'Not Found' }, status: :not_found
        end

        def index
          heritages = WorldHeritage.where(heritages_params).page(params[:page]).per(params[:per_page])

          render json: { total_pages: heritages.total_pages, current_page: heritages.current_page, data: heritages }
        end

        def show
          render json: WorldHeritage.find(params[:id])
        end

        private

        def heritages_params
          params.permit(:category, :date_inscribed, :states_name_en, :region_en)
        end
      end
    end
  end
end
