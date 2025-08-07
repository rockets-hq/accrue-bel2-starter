Rails.application.routes.draw do
  mount GraphiQL::Rails::Engine, at: "/docs", graphql_path: "/graphql" unless Rails.env.production?

  post "/graphql", to: "graphql#execute"
  # For details on the DSL available within this file, see https://guides.rubyonrails.org/routing.html
end
