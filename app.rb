require 'debug'
require 'awesome_print'
require 'bcrypt'
require 'securerandom'

class App < Sinatra::Base
  configure do
    enable :sessions
    set :session_secret, SecureRandom.hex(64)
  end

  def db
    return @db if @db
 
    @db = SQLite3::Database.new(DB_PATH)
    @db.results_as_hash = true
    @db
  end

  get '/' do
    @cookies = db.execute("SELECT * FROM cookies")
    erb(:"index")
  end

  get '/cookies/new' do
    erb(:"new")
  end

  get '/login' do
    erb(:"login")
  end

  post '/login' do
    request_username = params[:username]
    request_plain_password = params[:password]

    user = db.execute("SELECT *
            FROM users
            WHERE username = ?",
            request_username).first

    unless user
      ap "/login : Invalid username."
      status 401
      redirect "/login"
    end

    db_id = user["id"].to_i
    ap db_id
    db_password_hashed = user["password"].to_s

    bcrypt_db_password = BCrypt::Password.new(db_password_hashed)
    if bcrypt_db_password == request_plain_password
      ap "/login : Logged in "
      session[:user_id] = db_id
      ap session[:user_id]
      redirect("/")
    else
      ap "/login : Invalid password."
      status 401
      redirect '/login'
    end
  end

  post '/logout' do
    session.clear
    redirect '/'
  end

  post '/cookies' do
    flavor = params['flavor']
    description = params['description']
    image = params['image']
    price = params['price']

    db.execute('INSERT INTO cookies (flavor, description, image, price) VALUES (?, ?, ?, ?)',[flavor, description, image, price])

    redirect '/'
  end

  get '/cookies/:id' do |id|
    @cookie = db.execute("SELECT * FROM cookies WHERE id = ?", [id]).first
    erb(:"show")
  end

  get '/cookies/:id/edit' do |id|
    @cookie = db.execute("SELECT * FROM cookies WHERE id = ?", [id]).first
    erb(:"edit")
  end

  post '/cookies/:id/update' do |id|
    new_flavor = params["cookie_newflavor"]
    new_description = params["cookie_newdescription"]
    new_image = params["cookie_newimage"]
    new_price = params["cookie_newprice"]

    db.execute(
      "UPDATE cookies SET flavor = ?, description = ?, image = ?, price = ? WHERE id = ?",
      [new_flavor, new_description, new_image, new_price, id]
    )

    redirect "/cookies/#{id}"
  end

  post '/cookies/:id/delete' do |id|
    db.execute("DELETE FROM cookies WHERE id = ?", [id])
    redirect "/"
  end
end