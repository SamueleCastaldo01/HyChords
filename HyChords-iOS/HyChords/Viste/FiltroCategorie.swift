import SwiftUI

/// Menu delle categorie, condiviso da Ricerca e Raccolte.
struct FiltroCategorie: View {
    @Binding var categorie: Set<Categoria>

    var body: some View {
        Menu("Filtra", systemImage: "line.3.horizontal.decrease") {
            Section("Mostra solo") {
                ForEach(Categoria.allCases) { categoria in
                    Toggle(categoria.nome, isOn: Binding(
                        get: { categorie.contains(categoria) },
                        set: { attiva in
                            if attiva { categorie.insert(categoria) } else { categorie.remove(categoria) }
                        }
                    ))
                }
            }
            if !categorie.isEmpty {
                Button("Rimuovi filtri", systemImage: "xmark", role: .destructive) { categorie = [] }
            }
        }
        .menuActionDismissBehavior(.disabled)
        .symbolVariant(categorie.isEmpty ? .none : .fill)
        .accessibilityValue(categorie.isEmpty ? "Nessun filtro" : categorie.map(\.nome).sorted().joined(separator: ", "))
    }
}

/// Riga di un elenco di cantici: numero e titolo.
struct RigaCantico: View {
    let num: String
    let titolo: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(num)
                .font(.custom(Carattere.semigrassetto, size: 18, relativeTo: .body).monospacedDigit())
                .foregroundStyle(.tint)
                .frame(minWidth: 40, alignment: .trailing)
            Text(titolo)
                .font(.custom(Carattere.normale, size: 18, relativeTo: .body))
        }
        .accessibilityElement(children: .combine)
    }
}
