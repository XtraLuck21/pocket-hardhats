enum CharacterStyle: String, CaseIterable {
    case people, animals
    static let defaultsKey = "PocketHardhats.characterStyle"

    func label(in language: CrewLanguage) -> String {
        switch self {
        case .people: language.text("People", "人物")
        case .animals: language.text("Animals", "动物")
        }
    }
}

enum Animal: String, CaseIterable, Codable {
    case cat, dog, rabbit, bear, penguin, hamster

    // Use the original balanced assignment, never the current task or manually chosen trade.
    init(original: Occupation) {
        switch original {
        case .digger: self = .cat
        case .bricklayer: self = .dog
        case .hauler: self = .rabbit
        case .carpenter: self = .bear
        case .inspector: self = .penguin
        case .drafter: self = .hamster
        }
    }

    var helmet: AnimalHelmet {
        switch self {
        case .cat: .periwinkle
        case .dog: .sage
        case .rabbit: .amber
        case .bear: .sky
        case .penguin: .coral
        case .hamster: .lilac
        }
    }

    func label(in language: CrewLanguage) -> String {
        switch self {
        case .cat: language.text("Orange cat", "橘猫")
        case .dog: language.text("Puppy", "小狗")
        case .rabbit: language.text("Rabbit", "兔子")
        case .bear: language.text("Bear", "小熊")
        case .penguin: language.text("Penguin", "企鹅")
        case .hamster: language.text("Hamster", "仓鼠")
        }
    }
}

enum AnimalHelmet: String, CaseIterable, Codable {
    case amber, coral, sage, lilac, sky, rose, periwinkle, ivory

    func label(in language: CrewLanguage) -> String {
        switch self {
        case .amber: language.text("Amber", "琥珀黄")
        case .coral: language.text("Coral", "珊瑚红")
        case .sage: language.text("Sage", "鼠尾草绿")
        case .lilac: language.text("Lilac", "丁香紫")
        case .sky: language.text("Sky", "天空蓝")
        case .rose: language.text("Rose", "蔷薇粉")
        case .periwinkle: language.text("Periwinkle", "蓝紫色")
        case .ivory: language.text("Ivory", "象牙白")
        }
    }
}

struct AnimalLook: Equatable {
    let animal: Animal
    let helmet: AnimalHelmet

    init(_ animal: Animal, helmet: AnimalHelmet? = nil) {
        self.animal = animal
        self.helmet = helmet ?? animal.helmet
    }
}
