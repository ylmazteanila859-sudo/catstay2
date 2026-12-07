/// false = always use the OpenStreetMap map (no Google key needed).
const bool googleMapsEnabled = true;

/// true = listings that have no photos show a stock photo (tagged "Sample photo").
/// Set to false once owners upload real photos.
const bool showSamplePhotos = true;

/// Home banner. The admin can replace it from the Dashboard (saved in Firestore settings/app).
/// Free stock photos from Pexels (free to use). I could not open these links from my
/// side, so if one looks broken, swap it for another image link.
const String defaultHeroUrl =
    'https://images.pexels.com/photos/13458422/pexels-photo-13458422.jpeg?auto=compress&cs=tinysrgb&w=1600';

const List<String> samplePhotos = [
  'https://images.pexels.com/photos/4906392/pexels-photo-4906392.jpeg?auto=compress&cs=tinysrgb&w=1200',
  'https://images.pexels.com/photos/4906398/pexels-photo-4906398.jpeg?auto=compress&cs=tinysrgb&w=1200',
  'https://images.pexels.com/photos/6440008/pexels-photo-6440008.jpeg?auto=compress&cs=tinysrgb&w=1200',
  'https://images.pexels.com/photos/35350891/pexels-photo-35350891/free-photo-of-modern-apartment-building-facade-in-kuching.jpeg?auto=compress&cs=tinysrgb&w=1200',
  'https://images.pexels.com/photos/20852247/pexels-photo-20852247/free-photo-of-exterior-of-an-apartment-building.jpeg?auto=compress&cs=tinysrgb&w=1200',
  'https://images.pexels.com/photos/16891448/pexels-photo-16891448/free-photo-of-mezzanines-in-building.jpeg?auto=compress&cs=tinysrgb&w=1200',
];
