import 'package:flutter/material.dart';

import '../models/banana_variety.dart';
import '../theme/app_colors.dart';

const bananaVarieties = <BananaVariety>[
  BananaVariety(
    name: 'Pisang Cavendish',
    scientificName: 'Musa acuminata AAA',
    category: 'Commercial Banana',
    description:
        'A widely cultivated dessert banana with a smooth yellow peel, mild sweetness, and consistent shape.',
    flavour: 'Mild, clean, lightly sweet',
    texture: 'Soft and creamy when ripe',
    commonUses: ['Fresh eating', 'Smoothies', 'Desserts'],
    funFact: 'Cavendish is one of the most globally traded banana varieties.',
    length: '15-18 cm',
    region: 'Johor, Sabah',
    rating: 4.5,
    color: AppColors.blue,
  ),
  BananaVariety(
    name: 'Pisang Awak',
    scientificName: 'Musa acuminata ABB',
    category: 'Dual-purpose Banana',
    description:
        'A hardy local variety often used for cooking and fresh eating, especially when fully ripe.',
    flavour: 'Sweet with a mild tang',
    texture: 'Dense and slightly firm',
    commonUses: ['Fritters', 'Steaming', 'Fresh eating'],
    funFact: 'Pisang Awak is valued because it grows well in many local conditions.',
    length: '10-15 cm',
    region: 'Perak, Kedah',
    rating: 4.3,
    color: AppColors.freshGreen,
  ),
  BananaVariety(
    name: 'Pisang Mas',
    scientificName: 'Musa acuminata AA',
    category: 'Dessert Banana',
    description:
        'A small golden banana prized for its sweet aroma, honey-like flavour, and attractive ripe colour.',
    flavour: 'Very sweet, aromatic, honey-like',
    texture: 'Creamy and tender',
    commonUses: ['Fresh eating', 'Desserts', 'Jam'],
    funFact: 'The word Mas means gold, referring to its golden-yellow ripe skin.',
    length: '8-12 cm',
    region: 'Kelantan, Pahang',
    rating: 4.9,
    color: AppColors.gold,
  ),
  BananaVariety(
    name: 'Pisang Raja Udang',
    scientificName: 'Musa acuminata AAA',
    category: 'Red Dessert Banana',
    description:
        'A distinctive red-skinned banana variety with a plump shape and sweet dessert-style flesh.',
    flavour: 'Sweet, aromatic, lightly creamy',
    texture: 'Soft and dense when ripe',
    commonUses: ['Fresh eating', 'Desserts', 'Display variety'],
    funFact:
        'Pisang Raja Udang is often associated with reddish to deep-purple peel tones when mature.',
    length: '12-18 cm',
    region: 'Local markets',
    rating: 4.7,
    color: AppColors.purple,
  ),
  BananaVariety(
    name: 'Pisang Tanduk',
    scientificName: 'Musa paradisiaca ABB',
    category: 'Plantain Banana',
    description:
        'A long curved banana with firm flesh, commonly cooked because of its size and starchy texture.',
    flavour: 'Mild and starchy',
    texture: 'Firm before cooking, soft after frying',
    commonUses: ['Fritters', 'Chips', 'Cooking'],
    funFact: 'Tanduk means horn, inspired by its long curved shape.',
    length: '25-35 cm',
    region: 'Selangor, Perak',
    rating: 4.6,
    color: AppColors.goldDark,
  ),
];

final demoScanResults = <ScanResult>[
  ScanResult(
    variety: bananaVarieties[2],
    confidence: 96,
    dateLabel: 'Today, 09:14 AM',
    source: 'Camera',
  ),
  ScanResult(
    variety: bananaVarieties[3],
    confidence: 87,
    dateLabel: 'Yesterday, 03:28 PM',
    source: 'Gallery',
    verified: false,
  ),
  ScanResult(
    variety: bananaVarieties[4],
    confidence: 88,
    dateLabel: 'Sun, 10:33 AM',
    source: 'Camera',
  ),
];
