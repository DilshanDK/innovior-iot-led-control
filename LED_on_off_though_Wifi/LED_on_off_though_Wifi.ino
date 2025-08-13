#include <ESP8266WiFi.h>
#include <ESP8266WebServer.h>

// Wi-Fi credentials
const char* ssid = "DILSHAN";      // Replace with your Wi-Fi SSID
const char* password = "12345678"; // Replace with your Wi-Fi password

// LED pin
const int ledPin = 2; // GPIO 2 (D4 on NodeMCU)

// Initialize the web server on port 80
ESP8266WebServer server(80);

void setup() {
  // Set LED pin as output
  pinMode(ledPin, OUTPUT);
  digitalWrite(ledPin, LOW); // LED off initially (adjust for active-low)

  // Start serial communication for debugging
  Serial.begin(115200);

  // Connect to Wi-Fi
  connectToWiFi();

  // Define HTTP endpoints
  server.on("/", handleRoot); // Serve HTML interface
  server.on("/LEDON", handleLedOn);
  server.on("/LEDOFF", handleLedOff);

  // Handle invalid requests
  server.onNotFound([]() {
    server.send(404, "text/plain", "Endpoint not found");
  });

  // Start the server
  server.begin();
  Serial.println("HTTP server started");
}

void loop() {
  // Handle incoming client requests
  server.handleClient();

  // Check Wi-Fi connection and reconnect if lost
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("Wi-Fi disconnected, attempting to reconnect...");
    connectToWiFi();
  }

  // Feed the ESP8266 watchdog
  yield();
}

// Function to connect/reconnect to Wi-Fi
void connectToWiFi() {
  WiFi.begin(ssid, password);
  Serial.print("Connecting to Wi-Fi");
  int attempts = 0;
  while (WiFi.status() != WL_CONNECTED && attempts < 20) {
    delay(500);
    Serial.print(".");
    yield();
    attempts++;
  }
  if (WiFi.status() == WL_CONNECTED) {
    Serial.println();
    Serial.print("Connected! IP address: ");
    Serial.println(WiFi.localIP());
  } else {
    Serial.println("Failed to connect to Wi-Fi");
  }
}

// Serve HTML interface
void handleRoot() {
  String html = "<html>";
  html += "<head><title>ESP8266 LED Control</title></head>";
  html += "<body style='text-align:center; font-family:Arial;'>";
  html += "<h1>ESP8266 LED Control</h1>";
  html += "<p><a href=\"/LEDON\"><button style='font-size:20px; padding:10px; background-color:#4CAF50; color:white;'>Turn ON</button></a></p>";
  html += "<p><a href=\"/LEDOFF\"><button style='font-size:20px; padding:10px; background-color:#f44336; color:white;'>Turn OFF</button></a></p>";
  html += "</body></html>";
  server.send(200, "text/html", html);
}

// LED control functions
void handleLedOn() {
  digitalWrite(ledPin, HIGH); // Adjust for active-low LED if needed
  Serial.println("LED ON");
  server.send(200, "text/plain", "LED ON");
}

void handleLedOff() {
  digitalWrite(ledPin, LOW); // Adjust for active-low LED if needed
  Serial.println("LED OFF");
  server.send(200, "text/plain", "LED OFF");
}