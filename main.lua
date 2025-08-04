local socket = require "socket"

-- Network variables
local server = nil
local client = nil
local connection = nil
local server_ip = ""
local port = 12345

-- Message variables
local message = ""
local received = ""

-- Game state
local state = "menu" -- "menu", "chat", "input_ip"
local role = nil -- "server", "client"
local ignore_next_textinput = false
local connection_timer = 0
local connecting = false

function love.load()
    -- Start in menu
end

function love.update(dt)
    if state == "chat" then
        if role == "server" and server then
            if connection then
                local data = connection:receive()
                if data then received = data end
            else
                connection = server:accept()
                if connection then connection:settimeout(0) end
            end
        elseif role == "client" and client then
            local data = client:receive()
            if data then received = data end
        end
    elseif state == "input_ip" and connecting then
        connection_timer = connection_timer + dt
        if connection_timer >= 5 then
            -- Timeout after 5 seconds
            if client then client:close() end
            client = nil
            server_ip = ""
            connecting = false
            connection_timer = 0
        end
    end
end

function love.draw()
    if state == "menu" then
        love.graphics.print("Press 'S' for Server or 'C' for Client", 10, 10)
    elseif state == "input_ip" then
        love.graphics.print("Enter server IP address:", 10, 10)
        love.graphics.print("IP: " .. server_ip, 10, 40)
        if connecting then
            love.graphics.print("Connecting... (" .. math.floor(5 - connection_timer) .. "s)", 10, 70)
        else
            love.graphics.print("Press Enter to connect", 10, 70)
        end
    elseif state == "chat" then
        if role == "server" then
            love.graphics.print("SERVER - Your IP: " .. (server_ip or "unknown"), 10, 10)
            love.graphics.print("Type: " .. message, 10, 40)
            love.graphics.print("Received: " .. received, 10, 70)
            love.graphics.print("Enter to send", 10, 100)
        else
            love.graphics.print("Type: " .. message, 10, 10)
            love.graphics.print("Received: " .. received, 10, 40)
            love.graphics.print(role:upper(), 10, 70)
            love.graphics.print("Enter to send", 10, 100)
        end
    end
end

function love.textinput(text)
    if ignore_next_textinput then
        ignore_next_textinput = false
        return
    end
    if state == "chat" then
        message = message .. text
    elseif state == "input_ip" and not connecting then
        server_ip = server_ip .. text
    end
end

function love.keypressed(key)
    if state == "menu" then
        if key == "s" then
            ignore_next_textinput = true
            role = "server"
            server = socket.bind("*", port)
            if server then
                server:settimeout(0)
                -- Get local IP address
                local s = socket.udp()
                s:setpeername("8.8.8.8", 80)
                server_ip = s:getsockname()
                s:close()
                state = "chat"
            end
        elseif key == "c" then
            ignore_next_textinput = true
            role = "client"
            server_ip = ""
            state = "input_ip"
        end
    elseif state == "input_ip" then
        if key == "return" and server_ip ~= "" and not connecting then
            connecting = true
            connection_timer = 0
            client = socket.connect(server_ip, port)
            if client then
                client:settimeout(0)
                state = "chat"
                connecting = false
            end
        elseif key == "backspace" and not connecting then
            server_ip = server_ip:sub(1, -2)
        end
    elseif state == "chat" then
        if key == "return" and message ~= "" then
            -- Send message
            if role == "server" and connection then
                connection:send(message .. "\n")
            elseif role == "client" and client then
                client:send(message .. "\n")
            end
            message = ""
        elseif key == "backspace" then
            message = message:sub(1, -2)
        end
    end
end


