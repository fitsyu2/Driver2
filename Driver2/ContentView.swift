//
//  ContentView.swift
//  Driver2
//
//  Created by Fitrah Syuhada on 13/11/25.
//

import SwiftUI
import MapKit
import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    @Published var location: CLLocationCoordinate2D?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        requestLocationPermission()
    }
    
    func requestLocationPermission() {
        locationManager.requestWhenInUseAuthorization()
    }
    
    func startLocationUpdates() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            return
        }
        locationManager.startUpdatingLocation()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        DispatchQueue.main.async {
            self.location = location.coordinate
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        DispatchQueue.main.async {
            self.authorizationStatus = status
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                self.startLocationUpdates()
            }
        }
    }
}

struct ContentView: View {
    @StateObject private var locationManager = LocationManager()
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: -6.2441, longitude: 106.7991), // Pasaraya Blok M
        span: MKCoordinateSpan(latitudeDelta: 0.001, longitudeDelta: 0.001) // ~50 meters zoom
    )
    @State private var mapPosition = MapCameraPosition.region(MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: -6.2441, longitude: 106.7991), // Pasaraya Blok M
        span: MKCoordinateSpan(latitudeDelta: 0.001, longitudeDelta: 0.001) // ~50 meters zoom
    ))
    @State private var showNavigationCard = false
    @State private var destination: CLLocationCoordinate2D?
    @State private var route: MKRoute?
    @State private var mapAnnotations: [MapAnnotation] = []
    @State private var mkRoutes: [MKRoute] = []
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $mapPosition, interactionModes: .all) {
                // Route polyline
                ForEach(mkRoutes, id: \.self) { route in
                    MapPolyline(route)
                        .stroke(.blue, lineWidth: 5)
                }
                
                // All markers including user location, start and end
                ForEach(mapAnnotations, id: \.id) { annotation in
                    if annotation.isUserLocation {
                        Annotation("Current Location", coordinate: annotation.coordinate) {
                            Circle()
                                .fill(.blue)
                                .frame(width: 16, height: 16)
                                .overlay(
                                    Circle()
                                        .stroke(.white, lineWidth: 3)
                                )
                                .shadow(radius: 3)
                        }
                    } else if annotation.isStart {
                        Annotation("Start", coordinate: annotation.coordinate) {
                            Image(systemName: "circle.fill")
                                .foregroundColor(.green)
                                .font(.title2)
                                .background(Color.white)
                                .clipShape(Circle())
                                .shadow(radius: 2)
                        }
                    } else {
                        Annotation("End", coordinate: annotation.coordinate) {
                            Image(systemName: "flag.fill")
                                .foregroundColor(.red)
                                .font(.title2)
                                .background(Color.white)
                                .clipShape(Circle())
                                .shadow(radius: 2)
                        }
                    }
                }
            }
            .mapControlVisibility(.automatic)
            .mapStyle(.standard)
                .ignoresSafeArea(.all)
                .onReceive(locationManager.$location) { location in
                    if let location = location {
                        print("📍 User location received: \(location)")
                        
                        // Always update position to user location with 50m zoom level
                        let newRegion = MKCoordinateRegion(
                            center: location,
                            span: MKCoordinateSpan(latitudeDelta: 0.0005, longitudeDelta: 0.0005) // ~50 meters
                        )
                        withAnimation(.easeInOut(duration: 1.0)) {
                            region = newRegion
                            mapPosition = .region(newRegion)
                        }
                        
                        // Add/update user location marker
                        mapAnnotations.removeAll { $0.isUserLocation }
                        mapAnnotations.append(MapAnnotation(coordinate: location, isUserLocation: true))
                        print("👤 User location marker added. Total annotations: \(mapAnnotations.count)")
                        
                        // Generate random destination when location is first received
                        if destination == nil {
                            generateRandomDestination(from: location)
                        }
                    }
                }
                .onAppear {
                    locationManager.startLocationUpdates()
                }
            
            // Bottom gray card
            BottomCardView()
            
                        // Floating navigation button - positioned above the gray card
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    VStack(spacing: 12) {
                        Button(action: {
                            showNavigationCard.toggle()
                        }) {
                            Circle()
                                .fill(Color.blue)
                                .frame(width: 56, height: 56)
                                .overlay(
                                    Image(systemName: "location.north")
                                        .foregroundColor(.white)
                                        .font(.title2)
                                )
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, UIScreen.main.bounds.height * 0.4 + 20) // Position above the gray card
            }
            
            // Navigation popup card
            if showNavigationCard {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        NavigationPopupCard(
                            userLocation: locationManager.location,
                            destination: destination
                        )
                            .transition(.asymmetric(
                                insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .move(edge: .trailing).combined(with: .opacity)
                            ))
                    }
                    .padding(.trailing, 16)
                    .padding(.bottom, UIScreen.main.bounds.height * 0.4 + 80) // Above both the card and button
                }
            }
        }
    }
    
    // MARK: - Helper Functions
    
    func generateRandomDestination(from userLocation: CLLocationCoordinate2D) {
        print("Generating destination from: \(userLocation)")
        // Generate random destination within 500m radius
        let radiusInDegrees = 500.0 / 111320.0 // Convert 500m to degrees (approximate)
        
        let randomAngle = Double.random(in: 0...(2 * Double.pi))
        let randomRadius = Double.random(in: 0...radiusInDegrees)
        
        let deltaLat = randomRadius * cos(randomAngle)
        let deltaLon = randomRadius * sin(randomAngle)
        
        let randomDestination = CLLocationCoordinate2D(
            latitude: userLocation.latitude + deltaLat,
            longitude: userLocation.longitude + deltaLon
        )
        
        print("Generated destination: \(randomDestination)")
        self.destination = randomDestination
        
        // Add annotations for start and destination (preserve user location marker)
        mapAnnotations.removeAll { !$0.isUserLocation }
        mapAnnotations.append(MapAnnotation(coordinate: userLocation, isStart: true))
        mapAnnotations.append(MapAnnotation(coordinate: randomDestination, isStart: false))
        print("Created annotations: \(mapAnnotations.count) items")
        
        // Calculate route
        calculateRoute(from: userLocation, to: randomDestination)
    }
    
    func calculateRoute(from start: CLLocationCoordinate2D, to end: CLLocationCoordinate2D) {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: start))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: end))
        request.transportType = .automobile
        
        let directions = MKDirections(request: request)
        directions.calculate { response, error in
            guard let route = response?.routes.first else {
                print("Error calculating route: \(error?.localizedDescription ?? "Unknown error")")
                return
            }
            
            DispatchQueue.main.async {
                self.route = route
                
                // Store the MKRoute directly for map display
                self.mkRoutes = [route]
                
                // Calculate region based on the actual route bounds for better visibility
                let routeBounds = route.polyline.boundingMapRect
                let routeRegion = MKCoordinateRegion(routeBounds)
                
                // Ensure minimum zoom level and add padding for the bottom card
                let minSpan = 0.005 // Minimum zoom level
                let paddingFactor = 1.8 // Generous padding for route visibility
                
                let latDelta = max(routeRegion.span.latitudeDelta * paddingFactor, minSpan)
                let lonDelta = max(routeRegion.span.longitudeDelta * paddingFactor, minSpan)
                
                // Adjust center upward to account for bottom card (60% visible map area)
                let centerOffsetFactor = 0.25 // Shift center up by 25% of span
                let adjustedCenterLat = routeRegion.center.latitude + (latDelta * centerOffsetFactor)
                
                let adjustedRegion = MKCoordinateRegion(
                    center: CLLocationCoordinate2D(latitude: adjustedCenterLat, longitude: routeRegion.center.longitude),
                    span: MKCoordinateSpan(latitudeDelta: latDelta, longitudeDelta: lonDelta)
                )
                
                withAnimation(.easeInOut(duration: 1.0)) {
                    self.region = adjustedRegion
                    self.mapPosition = .region(adjustedRegion)
                }
            }
        }
    }
}

// MARK: - Supporting Structures

struct MapAnnotation: Identifiable {
    let id = UUID()
    let coordinate: CLLocationCoordinate2D
    let isStart: Bool
    let isUserLocation: Bool
    
    init(coordinate: CLLocationCoordinate2D, isStart: Bool = false, isUserLocation: Bool = false) {
        self.coordinate = coordinate
        self.isStart = isStart
        self.isUserLocation = isUserLocation
    }
}

// MARK: - Route Visualization

struct RouteLineOverlay: View {
    let userLocation: CLLocationCoordinate2D?
    let destination: CLLocationCoordinate2D?
    
    var body: some View {
        Canvas { context, size in
            guard let userLocation = userLocation,
                  let destination = destination else { return }
            
            // Convert coordinates to screen points (simplified approach)
            let path = Path { path in
                // This is a simplified visualization - just draw a straight line
                path.move(to: CGPoint(x: size.width * 0.3, y: size.height * 0.4))
                path.addLine(to: CGPoint(x: size.width * 0.7, y: size.height * 0.6))
            }
            
            context.stroke(path, with: .color(.blue), style: StrokeStyle(lineWidth: 4))
        }
        .allowsHitTesting(false)
    }
}

struct RouteOverlay: UIViewRepresentable {
    let route: MKRoute?
    
    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        return mapView
    }
    
    func updateUIView(_ mapView: MKMapView, context: Context) {
        // Remove existing overlays
        mapView.removeOverlays(mapView.overlays)
        
        // Add new route overlay if available
        if let route = route {
            mapView.addOverlay(route.polyline)
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    class Coordinator: NSObject, MKMapViewDelegate {
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let polyline = overlay as? MKPolyline {
                let renderer = MKPolylineRenderer(polyline: polyline)
                renderer.strokeColor = .systemBlue
                renderer.lineWidth = 4.0
                return renderer
            }
            return MKOverlayRenderer()
        }
    }
}

struct NavigationPopupCard: View {
    let userLocation: CLLocationCoordinate2D?
    let destination: CLLocationCoordinate2D?
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Open in Map")
                .font(.headline)
                .foregroundColor(.black)
            
            VStack(spacing: 12) {
                // Google Maps
                Button(action: {
                    // Open in Google Maps
                }) {
                    HStack {
                        ZStack {
                            Circle()
                                .fill(Color.white)
                                .frame(width: 24, height: 24)
                                .overlay(
                                    Circle()
                                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                                )
                            
                            Text("G")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(Color(red: 0.26, green: 0.52, blue: 0.96))
                        }
                        
                        Text("Google Maps")
                            .foregroundColor(.black)
                        Spacer()
                    }
                }
                
                // Apple Maps
                Button(action: {
                    // Open in Apple Maps
                }) {
                    HStack {
                        Image(systemName: "map")
                            .foregroundColor(Color(red: 0.0, green: 0.48, blue: 1.0))
                            .frame(width: 24, height: 24)
                        
                        Text("Apple Maps")
                            .foregroundColor(.black)
                        Spacer()
                    }
                }
                
                // Magic Traffic Light
                Button(action: {
                    // Use destination coordinates if available, otherwise use a default
                    let lat = destination?.latitude ?? -6.2441
                    let lng = destination?.longitude ?? 106.7991
                    runSiriShortcut(latitude: lat, longitude: lng)
                }) {
                    HStack {
                        ZStack {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.black)
                                .frame(width: 24, height: 24)
                            
                            VStack(spacing: 2) {
                                Circle()
                                    .fill(Color.red)
                                    .frame(width: 4, height: 4)
                                Circle()
                                    .fill(Color.yellow)
                                    .frame(width: 4, height: 4)
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: 4, height: 4)
                            }
                        }
                        
                        Text("Magic Traffic Light")
                            .foregroundColor(.black)
                        Spacer()
                    }
                }
            }
            .font(.system(size: 16))
        }
        .padding(20)
        .frame(width: 220, height: UIScreen.main.bounds.height * 0.2)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
    }
}

func runSiriShortcut(latitude: Double, longitude: Double) {
    let urlString = "magictrafficlight://route?lat=\(latitude)&lng=\(longitude)"

    if let url = URL(string: urlString) {
        #if os(macOS)
        NSWorkspace.shared.open(url)
        print("Siri Shortcut opened successfully with coordinates: \(latitude), \(longitude)")
        #else
        UIApplication.shared.open(url) { success in
            if success {
                print("Siri Shortcut opened successfully with coordinates: \(latitude), \(longitude)")
            } else {
                print("Failed to open Siri Shortcut.")
            }
        }
        #endif
    }
}

struct BottomCardView: View {
    var body: some View {
        VStack {
            Image("OTW")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
        }
//        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .frame(height: UIScreen.main.bounds.height * 0.4)
        .background(Color.white)
        .cornerRadius(16, corners: [.topLeft, .topRight])
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }
}

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

#Preview {
    ContentView()
}
