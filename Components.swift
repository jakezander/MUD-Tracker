//
//  Components.swift
//  MUD Tracker
//
//  Created by Jake From State Farm on 10/29/25.
//
import SwiftUI

struct SectionHeader: ViewModifier {
    func body(content: Content) -> some View {
        content.font(.subheadline).foregroundStyle(.secondary).textCase(.uppercase)
    }
}

extension View { func sectionHeader() -> some View { modifier(SectionHeader()) } }
