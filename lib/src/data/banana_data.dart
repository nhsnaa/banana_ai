// Curated reference content shown in the BananaID library; this is not model
// training data and does not affect image predictions.
import '../models/banana_variety.dart';
import '../theme/app_colors.dart';

const bananaVarieties = <BananaVariety>[
  BananaVariety(
    name: 'Pisang Cavendish',
    imageAsset: 'assets/images/pisang_cavendish.png',
    scientificName: 'Musa cultivar (AAA group)',
    category: 'Commercial dessert banana',
    description:
        'A widely cultivated dessert banana with a thick peel, smooth texture, and mild sweet flavour when ripe.',
    flavour: 'Mild, clean, lightly sweet',
    texture: 'Fine and soft when ripe',
    commonUses: ['Fresh eating', 'Smoothies', 'Desserts'],
    funFact: 'Cavendish is one of the most globally traded banana varieties.',
    length: 'Typical 15-22 cm',
    visualFeatures:
        'Medium-long, evenly curved fruit with a smooth, thick peel.',
    ripenessCue: 'A yellow peel indicates a ripe dessert fruit.',
    ripenessSummary: 'Yellow when ripe',
    reference: 'Department of Agriculture Malaysia: Pakej Teknologi Pisang.',
    color: AppColors.blueAccent,
  ),
  BananaVariety(
    name: 'Pisang Shaba',
    imageAsset: 'assets/images/pisang_shaba.png',
    scientificName: 'Musa cultivar (Saba type)',
    category: 'Cooking Banana',
    description:
        'A firm cooking banana with dense flesh that is commonly used in fried snacks and traditional preparation.',
    flavour: 'Mild, starchy, lightly sweet when ripe',
    texture: 'Firm and dense',
    commonUses: ['Fritters', 'Cooking', 'Steaming'],
    funFact:
        'Pisang Shaba is often selected for cooking because it holds its texture well.',
    length: 'Typical size varies',
    visualFeatures:
        'Short-to-medium, thick fruit that often appears more angular than dessert bananas.',
    ripenessCue:
        'Green fruit is firmer; yellowing indicates increased ripeness.',
    ripenessSummary: 'Yellowing peel',
    reference:
        'Curated project entry. Local cultivar names may vary by market and region.',
    color: AppColors.greenAccent,
  ),
  BananaVariety(
    name: 'Pisang Mas',
    imageAsset: 'assets/images/pisang_mas.png',
    scientificName: 'Musa cultivar (AA group)',
    category: 'Dessert Banana',
    description:
        'A small golden banana prized for its sweet aroma, honey-like flavour, and attractive ripe colour.',
    flavour: 'Very sweet, aromatic, honey-like',
    texture: 'Creamy and tender',
    commonUses: ['Fresh eating', 'Desserts', 'Jam'],
    funFact:
        'The word Mas means gold, referring to its golden-yellow ripe skin.',
    length: 'Typical 8-12 cm',
    visualFeatures:
        'Small, slender fruit with a thin peel that becomes golden yellow when ripe.',
    ripenessCue: 'A golden-yellow peel is a common ripe stage.',
    ripenessSummary: 'Golden-yellow peel',
    reference: 'Department of Agriculture Malaysia: Pakej Teknologi Pisang.',
    color: AppColors.goldAccent,
  ),
  BananaVariety(
    name: 'Pisang Raja Udang',
    imageAsset: 'assets/images/pisang_raja_udang.png',
    scientificName: 'Musa cultivar (Raja Udang)',
    category: 'Red Dessert Banana',
    description:
        'A distinctive red-skinned banana variety with a plump shape and sweet dessert-style flesh.',
    flavour: 'Sweet, aromatic, lightly creamy',
    texture: 'Soft and dense when ripe',
    commonUses: ['Fresh eating', 'Desserts', 'Display variety'],
    funFact:
        'Pisang Raja Udang is often associated with reddish to deep-purple peel tones when mature.',
    length: 'Typical size varies',
    visualFeatures:
        'Plump fruit with reddish to deep-purple peel tones when mature.',
    ripenessCue:
        'Red Dacca peel is described from red-purple before maturity to orange-red or deep red/maroon when mature. Check firmness too; colour alone can vary.',
    ripenessSummary: 'Colour and firmness',
    reference:
        'Musa Germplasm Information System: Pisang Raja Udang accession data; USDA-ARS Musa Taxonomic Reference Collection: Red Dacca peel-colour descriptors.',
    color: AppColors.purpleAccent,
  ),
  BananaVariety(
    name: 'Pisang Tanduk',
    imageAsset: 'assets/images/pisang_tanduk.png',
    scientificName: 'Musa cultivar (Horn plantain type)',
    category: 'Plantain Banana',
    description:
        'A long curved banana with firm flesh, commonly cooked because of its size and starchy texture.',
    flavour: 'Mild and starchy',
    texture: 'Firm before cooking, soft after frying',
    commonUses: ['Fritters', 'Chips', 'Cooking'],
    funFact: 'Tanduk means horn, inspired by its long curved shape.',
    length: 'Typical 25-40 cm',
    visualFeatures:
        'Very long, horn-like curved fruit with a large diameter and firm flesh.',
    ripenessCue: 'The peel changes from light green to yellow as it ripens.',
    ripenessSummary: 'Green to yellow peel',
    reference:
        'Malaysian Palm Oil Board: Pisang Tanduk technical transfer note.',
    color: AppColors.goldDarkAccent,
  ),
];

// flutter run -d A6UOEYIZ8PH6INON
// flutter run -d A6UOEYIZ8PH6INON --dart-define-from-file=.env.local.json
