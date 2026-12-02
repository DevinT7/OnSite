import Foundation

/// Sample content: places and reviewers are fictional.
enum SampleData {
    static let places: [Place] = [
        Place(id: "marisol", name: "Hotel Marisol", type: "Hotel", city: "Tulum, Mexico", scene: .beach, price: "~$130/night"),
        Place(id: "selva", name: "Casa Selva", type: "Hotel", city: "Tulum, Mexico", scene: .forest, price: "~$90/night"),
        Place(id: "sacha", name: "Cenote Sac Ha snorkel tour", type: "Excursion", city: "Tulum, Mexico", scene: .cenote, price: "$45/person"),
        Place(id: "azulejo", name: "Casa Azulejo", type: "Hotel", city: "Lisbon, Portugal", scene: .city, price: "~€78/night"),
        Place(id: "rita", name: "Tasca da Rita", type: "Restaurant", city: "Lisbon, Portugal", scene: .restaurant, price: "~€15/person"),
        Place(id: "banff", name: "Banff National Park", type: "Destination", city: "Alberta, Canada", scene: .mountain, price: "Camping CA$40/night"),
        Place(id: "bamboo", name: "Arashiyama bamboo walk", type: "Excursion", city: "Kyoto, Japan", scene: .forest, price: "Free"),
        Place(id: "pholan", name: "Pho Lan Street Kitchen", type: "Restaurant", city: "Hanoi, Vietnam", scene: .night, price: "~$2/bowl"),
    ]
    private static let byId = Dictionary(uniqueKeysWithValues: places.map { ($0.id, $0) })
    static func place(_ id: String) -> Place { byId[id]! }

    private typealias Row = (String, Profile, String, Int, String, String, String, Int, Int)
    private static let rows: [Row] = [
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
