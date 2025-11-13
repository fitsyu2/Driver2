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
        center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
        span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
    )
    @State private var showNavigationCard = false
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Map(coordinateRegion: $region, showsUserLocation: true, userTrackingMode: .constant(.none))
                .ignoresSafeArea(.all)
                .onReceive(locationManager.$location) { location in
                    if let location = location {
                        region.center = location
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
                    Button(action: {
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                            showNavigationCard.toggle()
                        }
                    }) {
                        Image(systemName: "location.north.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 50, height: 50)
                            .background(Color.blue)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
                    }
                    .padding(.trailing, 16)
                    .padding(.bottom, UIScreen.main.bounds.height * 0.4 + 10) // 10px above the gray card
                }
            }
            
            // Navigation popup card
            if showNavigationCard {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        NavigationPopupCard()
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
}

struct NavigationPopupCard: View {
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
                    // Open in Magic Traffic Light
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

struct BottomCardView: View {
    var body: some View {
        VStack {
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .frame(height: UIScreen.main.bounds.height * 0.4)
        .background(Color.gray)
        .cornerRadius(16, corners: [.topLeft, .topRight])
        .ignoresSafeArea(edges: .bottom)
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
