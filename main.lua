local socket = require "socket"

-- Network variables
local isServer = false
local server = nil
local client = nil
local connection = nil
local host = "localhost"
local port = 12345

-- UI variables
local currentMessage = ""
local receivedMessage = ""
local mode = "menu" -- "menu", "server", "client"
local font = nil

function love.load()
    font = love.graphics.newFont(20)
    love.graphics.setFont(font)
end

function love.update(dt)
    if mode == "server" then
        -- Server mode: accept connections and receive messages
        if server and not connection then
            connection = server:accept()
            if connection then
                connection:settimeout(0) -- Non-blocking
            end
        end
        
        if connection then
            local data, err = connection:receive()
            if data then
                receivedMessage = data
            end
        end
        
    elseif mode == "client" then
        -- Client mode: receive messages
        if client then
            local data, err = client:receive()
            if data then
                receivedMessage = data
            end
        end
    end
end

function love.draw()
    if mode == "menu" then
        love.graphics.print("Press 'S' to start as Server", 50, 100)
        love.graphics.print("Press 'C' to connect as Client", 50, 130)
        love.graphics.print("Press 'Escape' to quit", 50, 160)
        
    elseif mode == "server" then
        love.graphics.print("Server Mode - Waiting for client...", 50, 50)
        if connection then
            love.graphics.print("Client connected!", 50, 80)
        end
        love.graphics.print("Type your message: " .. currentMessage, 50, 150)
        love.graphics.print("Received: " .. receivedMessage, 50, 200)
        love.graphics.print("Press Enter to send, Escape to quit", 50, 250)
        
    elseif mode == "client" then
        love.graphics.print("Client Mode - Connected to server", 50, 50)
        love.graphics.print("Type your message: " .. currentMessage, 50, 150)
        love.graphics.print("Received: " .. receivedMessage, 50, 200)
        love.graphics.print("Press Enter to send, Escape to quit", 50, 250)
    end
end

function love.textinput(text)
    if mode == "server" or mode == "client" then
        currentMessage = currentMessage .. text
    end
end

function love.keypressed(key)
    if key == "escape" then
        -- Clean up connections
        if connection then connection:close() end
        if client then client:close() end
        if server then server:close() end
        love.event.quit()
        
    elseif mode == "menu" then
        if key == "s" then
            -- Start as server
            mode = "server"
            server = socket.bind(host, port)
            if server then
                server:settimeout(0) -- Non-blocking
                print("Server started on " .. host .. ":" .. port)
            else
                print("Failed to start server")
                mode = "menu"
            end
            
        elseif key == "c" then
            -- Connect as client
            mode = "client"
            client = socket.connect(host, port)
            if client then
                client:settimeout(0) -- Non-blocking
                print("Connected to server")
            else
                print("Failed to connect to server")
                mode = "menu"
            end
        end
        
    elseif mode == "server" or mode == "client" then
        if key == "return" then
            -- Send message
            if currentMessage ~= "" then
                if mode == "server" and connection then
                    connection:send(currentMessage .. "\n")
                elseif mode == "client" and client then
                    client:send(currentMessage .. "\n")
                end
                currentMessage = ""
            end
            
        elseif key == "backspace" then
            -- Remove last character
            currentMessage = currentMessage:sub(1, -2)
        end
    end
end
