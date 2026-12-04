import Foundation

/// Sample content: places and reviewers are fictional. Clips are stock footage.
enum SampleData {
    static let places: [Place] = [
        Place(id: "tsuki", name: "Hotel Tsuki Shinjuku", kind: .stay, city: "Tokyo, Japan", area: "Shinjuku, 6 min to the station", scene: .city, cost: 165, vibes: [.nightlife, .food], clipKey: "azulejo"),
        Place(id: "komorebi", name: "Ryokan Komorebi", kind: .stay, city: "Tokyo, Japan", area: "Asakusa, tatami rooms", scene: .forest, cost: 120, vibes: [.culture, .wellness], clipKey: "selva"),
        Place(id: "foodwalk", name: "After-dark food walk", kind: .exp, city: "Tokyo, Japan", area: "Shinjuku, 3 hours", scene: .night, cost: 75, vibes: [.food, .nightlife], clipKey: "pholan"),
        Place(id: "fuji", name: "Mt Fuji and Hakone day trip", kind: .day, city: "Tokyo, Japan", area: "Leaves 7:30am, 11 hours", scene: .mountain, cost: 110, vibes: [.nature, .adventure], clipKey: "banff"),
        Place(id: "sensoji", name: "Senso-ji morning walk", kind: .exp, city: "Tokyo, Japan", area: "Asakusa, 2 hours", scene: .city, cost: 35, vibes: [.culture], clipKey: "bamboo"),
        Place(id: "marisol", name: "Hotel Marisol", kind: .stay, city: "Tulum, Mexico", area: "Beachfront, Zona Hotelera", scene: .beach, cost: 130, vibes: [.beach, .wellness]),
        Place(id: "selva", name: "Casa Selva", kind: .stay, city: "Tulum, Mexico", area: "Jungle side, free bikes", scene: .forest, cost: 90, vibes: [.nature, .hidden]),
        Place(id: "sacha", name: "Cenote Sac Ha snorkel tour", kind: .exp, city: "Tulum, Mexico", area: "Half day, van from town", scene: .cenote, cost: 45, vibes: [.adventure, .nature, .beach]),
        Place(id: "azulejo", name: "Casa Azulejo", kind: .stay, city: "Lisbon, Portugal", area: "Alfama, rooftop views", scene: .city, cost: 85, vibes: [.culture, .hidden]),
        Place(id: "rita", name: "Tasca da Rita dinner", kind: .exp, city: "Lisbon, Portugal", area: "Alfama, family-run tasca", scene: .restaurant, cost: 16, vibes: [.food, .hidden, .nightlife]),
        Place(id: "banff", name: "Banff National Park", kind: .exp, city: "Banff, Canada", area: "Shuttle from town, half day", scene: .mountain, cost: 40, vibes: [.nature, .adventure]),
        Place(id: "bamboo", name: "Arashiyama bamboo walk", kind: .exp, city: "Kyoto, Japan", area: "Early start, 2 hours", scene: .forest, cost: 0, vibes: [.nature, .culture]),
        Place(id: "pholan", name: "Pho Lan Street Kitchen", kind: .exp, city: "Hanoi, Vietnam", area: "Old Quarter, street stall", scene: .night, cost: 2, vibes: [.food, .hidden]),
    ]
    private static let byId = Dictionary(uniqueKeysWithValues: places.map { ($0.id, $0) })
    static func place(_ id: String) -> Place { byId[id]! }

    /// City short names in display order.
    static let cities = ["Tokyo", "Tulum", "Lisbon", "Banff", "Kyoto", "Hanoi"]
    static func places(in city: String) -> [Place] { places.filter { $0.cityShort == city } }
    static func cover(_ city: String) -> Place { city == "Tokyo" ? place("foodwalk") : places(in: city)[0] }

    static let best: [String: String] = [
        "tsuki": "Six minutes to Shinjuku Station and the late-night food alleys.",
        "komorebi": "The onsen bath and a real Japanese breakfast.",
        "foodwalk": "Seven food stops and a hidden six-seat bar.",
        "fuji": "The lake boat with a full view of Fuji on clear days.",
        "sensoji": "The temple at 6:30am, before the crowds.",
        "marisol": "Beach right out front, with free chairs for guests.",
        "selva": "Free bikes and quiet jungle casitas.",
        "sacha": "Guides stay in the water, and the second cenote is stunning.",
        "azulejo": "Rooftop views over Alfama for the price.",
        "rita": "Grilled sardines and house wine for about $16.",
        "banff": "Lake Louise at sunrise, before the shuttles arrive.",
        "bamboo": "Free, and magical before 7am.",
        "pholan": "A full bowl of pho for about $2.",
    ]
    static let headsUp: [String: String] = [
        "tsuki": "Rooms are small. Four bags fill the floor.",
        "komorebi": "Thin walls and no elevator.",
        "foodwalk": "Loud and crowded. Not a quiet night out.",
        "fuji": "Long day, and clouds can hide the mountain.",
        "sensoji": "Packed with tour groups after 10am.",
        "marisol": "Seaweed can be heavy from May to August.",
        "selva": "Mosquitoes at dusk, and far from nightlife.",
        "sacha": "The included lunch is just a sandwich.",
        "azulejo": "Five floors and no elevator.",
        "rita": "No reservations, so expect a wait at 8pm.",
        "banff": "The town is expensive. Bring groceries.",
        "bamboo": "Shorter than the photos suggest, and crowded by 9am.",
        "pholan": "Loud street, and the beef sells out by lunch.",
    ]
    /// Hotel to nearby places, with how far.
    static let near: [String: [(String, String)]] = [
        "tsuki": [("foodwalk", "5 min walk"), ("sensoji", "25 min by train"), ("fuji", "Bus from Shinjuku")],
        "komorebi": [("sensoji", "3 min walk"), ("foodwalk", "30 min by train"), ("fuji", "Bus from Shinjuku")],
        "marisol": [("sacha", "15 min drive")],
        "selva": [("sacha", "10 min drive")],
        "azulejo": [("rita", "4 min walk")],
    ]
    static let airport: [String: String] = [
        "Tokyo": "Haneda (HND)", "Tulum": "Tulum (TQO)", "Lisbon": "Lisbon (LIS)",
        "Banff": "Calgary (YYC)", "Kyoto": "Kansai (KIX)", "Hanoi": "Noi Bai (HAN)",
    ]
    static let dates = [TripDates(start: 6), TripDates(start: 13), TripDates(start: 20)]
    static let friendKinds = ["College friends", "Family friends", "Coworkers", "Club or team"]

    /// Sample user.
    static let helped = 42
    static let pastTrip = (placeId: "azulejo", dates: "Nov 28 to Dec 1", postBy: "Dec 15")

    private typealias Row = (String, Profile, String, Int, String, String, String, Int, Int)
    private static let rows: [Row] = [
        ("komorebi", .friends, "Kai R.", 5, "Four of us in one tatami room for $120 a night. The futons were comfy and the onsen bath was the best part of the trip.", "Bath hours end at 11pm. Go before dinner.", "2026-11-12", 14, 19),
        ("komorebi", .friends, "Maya and co", 4, "Felt like old Tokyo, five minutes from Senso-ji. Walls are thin, so keep it down after ten.", "Ask for a room on the garden side.", "2026-10-30", 9, 8),
        ("komorebi", .friends, "Jonah P.", 5, "Breakfast was grilled fish, rice and miso, and the owner taught us to fold our yukata.", "Breakfast is 7 to 9am only. Set an alarm.", "2026-11-20", 11, 14),
        ("komorebi", .couple, "Sora & Lee", 5, "Quiet, warm and spotless. The private bath slot at night was the highlight.", "Book the private bath at check-in. Slots fill up.", "2026-10-18", 12, 6),
        ("komorebi", .budget, "Ethan W.", 4, "$120 split three ways is cheaper than any hostel in Shinjuku.", "No elevator. Pack light.", "2026-09-28", 16, 22),
        ("komorebi", .solo, "Rin K.", 4, "The single tatami room was small but calm. A great base for early temple walks.", "Shoes off at the door. Bring easy slip-ons.", "2026-11-03", 10, 17),
        ("komorebi", .family, "The Parks", 3, "Kids loved the futons, but the steep stairs were hard with a toddler.", "Ask for the ground-floor family room.", "2026-10-08", 13, 5),
        ("komorebi", .couple, "Ava & Theo", 4, "Lovely, but our room had no air conditioning in September.", "Avoid the top floor in warm months.", "2026-09-14", 15, 9),
        ("komorebi", .budget, "Luis M.", 4, "Free green tea and a laundry room. Small things that saved us money.", "Laundry is ¥300 a load, coins only.", "2026-11-25", 8, 12),
        ("tsuki", .friends, "Dani O.", 4, "Six minutes to Shinjuku Station and the late-night food alleys. The room for four was tight but workable.", "Station lockers fit big suitcases.", "2026-11-15", 22, 11),
        ("tsuki", .budget, "Priya S.", 3, "$165 a night is steep, but splitting it with friends made it fine. Breakfast is extra.", "Skip the hotel breakfast. The bakery next door is half the price.", "2026-10-26", 30, 7),
        ("tsuki", .couple, "Mo & Jae", 5, "Our floor 18 view of the city lights. We left the curtains open all night.", "Ask for a high floor facing west.", "2026-11-08", 18, 10),
        ("tsuki", .solo, "Grace L.", 4, "Felt safe walking back at 1am. The front desk speaks great English.", "The east exit is the fastest way back.", "2026-10-12", 25, 15),
        ("tsuki", .friends, "Tyler B.", 3, "Great location, but the rooms are classic Tokyo small. Four bags filled the floor.", "Book two doubles instead of one quad.", "2026-11-22", 20, 6),
        ("foodwalk", .friends, "Nia S.", 5, "Seven stops in three hours, from yakitori under the train tracks to a tiny sake bar. We were stuffed.", "Skip dinner before. You won't need it.", "2026-11-24", 6, 16),
        ("foodwalk", .friends, "Owen C.", 5, "Our guide got us into a six-seat bar we never would have found. Best night of the trip.", "Wear shoes you can stand in for three hours.", "2026-11-10", 8, 12),
        ("foodwalk", .budget, "Sam K.", 4, "$75 per person including all the food and two drinks. Fair for Tokyo.", "Extra drinks are about ¥600, cash only.", "2026-10-29", 5, 9),
        ("foodwalk", .couple, "Lena & Ari", 4, "Fun and loud. Not a quiet date night, but we loved it.", "Tell the guide about allergies when you book.", "2026-10-15", 10, 7),
        ("foodwalk", .solo, "Kofi D.", 5, "Went alone and left with five new friends. The group was eight people.", "Book the Friday tour. It has the liveliest stops.", "2026-11-18", 7, 20),
        ("foodwalk", .family, "The Garcias", 3, "Kids liked the gyoza, but the bars are no place for a 9 year old.", "Family tours run earlier, from 5pm.", "2026-09-30", 9, 4),
        ("fuji", .friends, "Ben T.", 5, "Clear morning and a full view of Fuji from the lake boat. Long day, worth it.", "Sit on the right side of the bus for the first view.", "2026-11-06", 140, 13),
        ("fuji", .budget, "Hana T.", 4, "$110 covers the bus, boat and ropeway. Lunch isn't included.", "Bring snacks. Lunch stops are pricey.", "2026-10-20", 120, 9),
        ("fuji", .family, "Ito family", 4, "The ropeway over the steam vents was the kids' favorite part.", "It gets cold up top. Pack a jacket even in fall.", "2026-10-04", 95, 6),
        ("fuji", .solo, "Marta R.", 3, "Clouds hid the mountain all day. You can't control the weather.", "Check the Fuji live cam the night before.", "2026-11-16", 110, 11),
        ("sensoji", .solo, "Yui M.", 5, "At 6:30am the temple is calm and the light is golden. By 10 it's packed.", "Start at Kaminarimon gate before the shops open.", "2026-11-13", 12, 23),
        ("sensoji", .friends, "Alex & Sam", 4, "Our guide explained the fortune slips. Two of us got bad luck and tied them up.", "Bring ¥100 coins for the fortunes.", "2026-11-01", 15, 8),
        ("sensoji", .budget, "Chris N.", 4, "$35 per person with a guide, or free on your own. The guide was worth it for the history.", "Entry is free, so go back alone in the evening.", "2026-10-22", 18, 14),
        ("sensoji", .couple, "June & Ray", 5, "Warm melon pan from the stall behind the temple at 8am.", "The stall opens at 7:30am.", "2026-10-09", 20, 5),
        ("marisol", .friends, "Jules M.", 4, "Five of us in two rooms right on the sand. The rooftop happy hour is two for one.", "Happy hour is 5 to 7pm.", "2026-10-11", 30, 9),
        ("selva", .friends, "Kenzo F.", 4, "Free bikes for all of us and a group dinner in the garden.", "Reserve the long table a day ahead.", "2026-10-28", 24, 7),
        ("sacha", .friends, "Ola B.", 5, "Six of us snorkeling the second cenote. Best group photo of the trip.", "Bring a waterproof phone pouch.", "2026-11-12", 26, 10),
        ("azulejo", .friends, "Rosa M.", 3, "Two rooms for four of us, but five floors of stairs with bags.", "Pack a backpack, not a big suitcase.", "2026-10-18", 13, 8),
        ("rita", .friends, "Diego and co", 5, "They pushed two tables together for eight of us. The house wine kept coming.", "Call ahead for groups over six.", "2026-10-25", 7, 11),
        ("banff", .friends, "Ivy & Jo", 5, "Sunrise at the lake with my college roommates. Cold, early, perfect.", "Bring a thermos. Nothing is open at 5am.", "2026-09-22", 105, 9),
        ("pholan", .friends, "Quinn T.", 4, "Four bowls and four iced coffees for under $12.", "Sit at the back if you're a group.", "2026-11-14", 6, 13),
        ("marisol", .family, "Priya N.", 4, "Shallow beach right out front. Our 4 and 7 year old played here all morning. Rooms are smaller than the photos.", "Ask for the ground-floor garden rooms if you have a stroller.", "2026-09-14", 35, 14),
        ("marisol", .budget, "Marco D.", 3, "Off-season rate was $140 a night, fair for Tulum. Breakfast isn't included and it's $22.", "Book direct. The hotel's own rate beat the booking apps.", "2026-08-30", 52, 9),
        ("marisol", .couple, "Hana & Lio", 5, "Sunset from the rooftop bar. That's the whole review.", "The rooftop closes at 9pm, earlier than the website says.", "2026-09-22", 18, 6),
        ("marisol", .solo, "Dee K.", 2, "Beautiful beach, but the sargassum seaweed was heavy the week I went. This is what it actually looked like.", "Check the sargassum report before booking May to August.", "2026-07-19", 64, 21),
        ("selva", .budget, "Jess T.", 4, "$95 a night in the jungle side of town. Ten minutes by bike to the beach, and the hotel lends bikes for free.", "Bring bug spray. The garden rooms get mosquitoes at dusk.", "2026-09-20", 28, 11),
        ("selva", .family, "The Haddads", 5, "Two-bedroom casita with a kitchen, so we cooked breakfast and saved a lot.", "The pool has no shallow end. Bring floaties for little ones.", "2026-09-06", 19, 8),
        ("selva", .solo, "Rafa M.", 3, "Quiet and clean, but far from the nightlife. Taxis back from the beach road were $15.", "Download inDrive. It was cheaper than street taxis.", "2026-08-22", 41, 13),
        ("sacha", .family, "The Okafors", 5, "Kid-size life jackets, and the guide stayed in the water with our two the whole time.", "Bring water shoes. The steps down are slippery.", "2026-09-02", 22, 11),
        ("sacha", .budget, "Sam R.", 4, "$45 including the van from town. The $30 tours skip the second cenote.", "Pay in pesos. Cards add a 6% fee.", "2026-08-11", 40, 17),
        ("sacha", .solo, "Ines V.", 4, "Joined a group of six as a solo traveler. Water is cold, about 24°C.", "The first departure at 8am is the quietest.", "2026-09-27", 31, 8),
        ("azulejo", .couple, "Tom & Bea", 4, "The view from room 402 over Alfama. Street noise until about midnight on weekends.", "Request a back-facing room if you sleep light.", "2026-06-08", 12, 12),
        ("azulejo", .family, "Ana P.", 2, "Five floors and no elevator. With luggage and a toddler this was rough.", "Not for strollers. Look elsewhere with small kids.", "2026-05-21", 9, 5),
        ("azulejo", .solo, "Kenji M.", 5, "The single room is tiny but spotless. The host drew me a map of the best viewpoints.", "Ask for the map at check-in.", "2026-09-30", 15, 26),
        ("rita", .budget, "Lena S.", 5, "Grilled sardines and a jug of house wine for €14.", "Cash only. There's an ATM two doors down.", "2026-06-13", 6, 19),
        ("rita", .couple, "Ravi & June", 4, "No reservations, so we waited 35 minutes at 8pm. Worth it.", "Arrive by 7:15 to skip the line.", "2026-09-05", 11, 7),
        ("rita", .family, "Carla B.", 3, "The kids menu is fries and chicken only. The staff were lovely with our boys.", "Order the half portions for kids instead.", "2026-08-17", 8, 10),
        ("banff", .family, "Mei & kids", 5, "We reached the lake at 7am before the shuttle crowds. By 10 it was packed.", "Book the Parks Canada shuttle two days ahead.", "2026-08-04", 140, 15),
        ("banff", .budget, "Jordan T.", 4, "Camped at Tunnel Mountain for CA$40 a night instead of a CA$400 hotel.", "Campsites open for booking in January and go fast.", "2026-07-26", 85, 13),
        ("banff", .solo, "Aisha R.", 4, "Walked Johnston Canyon on my own. Felt safe, lots of people on the trail.", "Bear spray rental is CA$12 a day in town.", "2026-09-09", 120, 22),
        ("bamboo", .solo, "Felix W.", 5, "Same path at 6:30am. By 11 you can't see the bamboo for the people.", "Take the first JR train from Kyoto Station.", "2026-04-12", 20, 31),
        ("bamboo", .couple, "Noor & Ade", 3, "Lovely, but it's a 10 minute walk, not the long forest the photos suggest.", "Combine it with Okochi Sanso garden next door.", "2026-04-03", 26, 4),
        ("bamboo", .budget, "Chris L.", 5, "Free to walk. Rent a bike near the station for ¥1,000 a day.", "Bike shops open at 9am.", "2026-05-15", 33, 16),
        ("pholan", .budget, "Minh A.", 5, "A full bowl of pho for 50,000₫, about $2.", "Go before 8am. They sell out of beef by lunch.", "2026-09-18", 4, 18),
        ("pholan", .family, "Daniels family", 4, "Plastic stools on the sidewalk and the kids loved it.", "Ask for no chili in the children's bowls.", "2026-08-25", 7, 9),
        ("pholan", .solo, "Tom H.", 5, "Ate here alone three mornings in a row. The owner started my order when she saw me coming.", "Point at the bowl you want. The menu is only in Vietnamese.", "2026-10-12", 5, 24),
        ("pholan", .couple, "Nina & Jo", 4, "Best broth of the trip, but it's loud and right on a busy street.", "Sit at the back tables if you want to talk.", "2026-10-28", 9, 6),
        ("pholan", .budget, "Duc V.", 4, "Still about $2 a bowl. Add a Vietnamese iced coffee for 20,000₫ more.", "They close at 1pm, not 2pm like Google says.", "2026-11-08", 6, 33),
        ("marisol", .budget, "Tasha W.", 4, "Paid $128 a night in October. The beach chairs are free for guests, which saves $20 a day.", "Skip the airport shuttle. A colectivo van costs $8.", "2026-10-19", 41, 12),
        ("marisol", .family, "Lopez family", 5, "The staff set up a kids' sandcastle kit every morning. Our 5 year old asked to come back.", "Rooms 101 to 106 open straight onto the sand.", "2026-10-05", 27, 7),
        ("marisol", .budget, "Ben K.", 3, "Good beach, but the wifi only works in the lobby.", "Bring a hotspot if you need to work.", "2026-11-02", 38, 15),
        ("selva", .couple, "Mia & Theo", 5, "Private plunge pool in the jungle and total quiet at night. We barely left.", "Book the casitas with the outdoor shower. They are the same price.", "2026-10-14", 22, 9),
        ("selva", .budget, "Ollie P.", 4, "$89 a night in early November, with free bikes and coffee in the morning.", "Rates jump 40% during spring break. Book by January.", "2026-11-06", 33, 20),
        ("selva", .family, "Rossi family", 4, "Hammocks everywhere and the kids loved spotting iguanas. Rooms are dim at night.", "Pack a small flashlight for the garden paths.", "2026-10-24", 25, 6),
        ("sacha", .couple, "Dana & Luis", 5, "We had the second cenote to ourselves for ten minutes. Unreal blue.", "Ask for the 8am group. Tour buses arrive at 10.", "2026-10-09", 18, 10),
        ("sacha", .budget, "Kofi A.", 3, "Fun, but the 'lunch included' was a sandwich and a soda.", "Eat in town before. Tacos near the bus station are $1 each.", "2026-10-30", 37, 14),
        ("sacha", .family, "Grace H.", 4, "Our 9 year old was nervous at first. The guide held her hand the whole first swim.", "Kids under 6 can't go into the second cenote.", "2026-11-04", 29, 5),
        ("azulejo", .budget, "Pedro S.", 4, "€78 a night for a double in the center. Breakfast is pastel de nata and good coffee.", "The hill up from the tram stop is steep with a suitcase.", "2026-10-03", 14, 18),
        ("azulejo", .couple, "Elle & Sam", 3, "Charming room, but the walls are thin and we heard everything next door.", "Bring earplugs or ask for room 501.", "2026-10-21", 11, 9),
        ("rita", .solo, "Yuki T.", 5, "They seated me at the counter and the cook explained every dish. Felt like a regular.", "Ask what the fish of the day is. It isn't on the menu.", "2026-10-16", 7, 27),
        ("rita", .budget, "Marta G.", 4, "€16 for soup, grilled fish and wine. Portions are big enough to share.", "Order one main for two and a side salad.", "2026-11-01", 5, 11),
        ("banff", .couple, "Ana & Ji", 5, "Sunrise canoe on Moraine Lake. Nothing in the photos prepared us for the color.", "Canoes are CA$140 an hour. Go at opening for the calm water.", "2026-09-18", 95, 8),
        ("banff", .budget, "Ravi P.", 3, "Gorgeous, but the town is expensive. A burger and a beer was CA$38.", "Buy groceries in Canmore before you drive in.", "2026-10-07", 110, 16),
        ("bamboo", .family, "Kim family", 4, "Easy walk with a stroller on the main path. It gets narrow and crowded after 9am.", "Use the side entrance near Nonomiya Shrine to avoid the crowds.", "2026-10-26", 24, 7),
        ("bamboo", .solo, "Lea B.", 4, "Quiet and calm on a rainy weekday. The rain kept most tour groups away.", "Check the forecast. Light rain is the best time to go.", "2026-11-10", 30, 19),
    ]

    static let reviews: [Review] = rows.enumerated().map { i, r in
        Review(id: "r\(i)", placeId: r.0, profile: r.1, author: r.2, rating: r.3, caption: r.4, tip: r.5, filmed: r.6, dist: r.7, visits: r.8)
    }
}
