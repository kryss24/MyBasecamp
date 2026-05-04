# app.rb
require 'sinatra'
require 'sinatra/activerecord'
require 'sinatra/flash'
require './models/user'
require './models/project'

require './config/environment'

set :database_file, 'config/database.yml'
enable :sessions
set :session_secret, ENV.fetch('SESSION_SECRET') {'nmmnbvcxzlkjhgfdsapoiuytrewqwqwertyuiopasdfghjklzxcvbnmmnbvcxzlkjhgfdsapoiuytrewqw' }
set :host_authorization, { permitted_hosts: [] }


get '/' do
    erb :index, layout: :layout
end

get '/signup' do
  if session[:user_id]
    redirect "/users/#{session[:user_id]}"
  end
  erb :signup, layout: :layout
end

get '/users' do
  @users = User.all
  erb :users, layout: :layout
end

post '/users' do
  user = User.new(
    username: params[:username],
    email: params[:email],
    password: params[:password]
  )

  if user.save
    session[:user_id] = user.id
    redirect "/users/#{user.id}"
  else
    @errors = user.errors.full_messages
    flash[:error] = @errors.join(", ")
    erb :signup
  end
end

get '/users/:id' do
  @user = User.find_by(id: params[:id])
  redirect '/login' unless @user
  erb :dashboard
end

# Simple confirmation page (GET)
get '/users/:id/delete' do
  @user = User.find_by(id: params[:id])
  erb :delete_account
end

# Actual deletion (POST)
post '/users/:id/delete' do
  user = User.find_by(id: params[:id])
  u_d = User.find_by(id: session[:user_id])
  if u_d.admin == true
    user.destroy
  elsif user.id == u_d.id
    user.destroy
    session.clear
    redirect '/signup'
  else
    status 403
    "Unauthorized"
  end
end
get '/login' do
  if session[:user_id]
    redirect "/users/#{session[:user_id]}"
  end
  erb :login
end

post '/login' do
  user = User.find_by(email: params[:email])
  # Vérification de l'existence de l'utilisateur et de l'authentification
  if user.nil?
    flash[:error] = "L'utilisateur n'existe pas"
    redirect '/login'
  end
  if user && user.authenticate(params[:password])
    # Connexion réussie
    # ... code de connexion ...
    session[:user_id] = user.id
    redirect "/users/#{user.id}"
  else
    flash[:error] = "Email ou mot de passe incorrect"
    redirect '/login'
  end
end

get '/logout' do
  session.clear
  redirect '/login'
end

helpers do
  def current_user
    @current_user ||= User.find_by(id: session[:user_id])
  end

  def logged_in?
    !!current_user
  end

  def admin?
    current_user && current_user.admin
  end
end

# GET: Admin control panel
get '/admin' do
  redirect '/' unless admin?
  @users = User.all
  erb :admin_dashboard
end

# Promote user
post '/users/:id/promote' do
  redirect '/' unless admin?
  user = User.find(params[:id])
  user.update(admin: true)
  redirect '/admin'
end

before '/users/:id/(promote|demote)' do
  redirect '/' unless admin?
end


# Demote user
post '/users/:id/demote' do
  redirect '/' unless admin?
  user = User.find(params[:id])
  user.update(admin: false)
  redirect '/admin'
end

get '/projects/new' do
  redirect '/login' unless logged_in?
  # @project = Project.new
  @projects = Project.all
  erb :project
end

post '/projects' do
  redirect '/login' unless logged_in?
  project = current_user.projects.build(
    title: params[:title],
    description: params[:description]
  )
  if project.save
    redirect "/projects/new"
  else
    @errors = project.errors.full_messages
    erb :project
  end
end

get '/projects/:id' do
  @project = Project.find_by(id: params[:id])
  halt(404, "Project not found") unless @project
  erb :project
end
get '/projects/:id/edit' do
  @project = Project.find_by(id: params[:id])
  @projects = Project.all
  halt(403, "Access denied") unless @project.user == current_user || User.find_by(id: session[:user_id]).admin == true
  erb :project
end

post '/projects/:id' do
  project = Project.find_by(id: params[:id])
  if project.user == current_user || User.find_by(id: session[:user_id]).admin == true
    project.update(title: params[:title], description: params[:description])
    redirect "/projects/#{project.id}"
  else
    status 403
    "Unauthorized"
  end
end

post '/projects/:id/delete' do
  project = Project.find_by(id: params[:id])
  if project.user == current_user || User.find_by(id: session[:user_id]).admin == true
    project.destroy
    redirect '/projects/new'
  else
    status 403
    "Unauthorized"
  end
end
