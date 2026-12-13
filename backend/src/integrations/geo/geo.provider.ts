import { Injectable } from '@nestjs/common';

/** IP → ISO country code (MaxMind GeoLite2). Chosen by `GEOIP_PROVIDER`. */
export abstract class GeoIpProvider {
  abstract countryForIp(ip: string): Promise<string | null>;
}

export interface ReverseGeocodeResult {
  city: string | null;
  country: string | null;
}

/** Rounded point → city and country. Chosen by `GEOCODER_PROVIDER`. */
export abstract class GeocoderProvider {
  abstract reverse(lat: number, lng: number): Promise<ReverseGeocodeResult>;
}

/** Treats every IP, including loopback, as Nigerian. */
@Injectable()
export class FakeGeoIpProvider extends GeoIpProvider {
  country: string | null = 'NG';

  countryForIp(): Promise<string | null> {
    return Promise.resolve(this.country);
  }
}

const CITIES: Array<{ city: string; country: string; lat: number; lng: number }> = [
  { city: 'Lagos', country: 'NG', lat: 6.5244, lng: 3.3792 },
  { city: 'Ikeja', country: 'NG', lat: 6.6018, lng: 3.3515 },
  { city: 'Lekki', country: 'NG', lat: 6.4698, lng: 3.5852 },
  { city: 'Abuja', country: 'NG', lat: 9.0765, lng: 7.3986 },
  { city: 'Port Harcourt', country: 'NG', lat: 4.8156, lng: 7.0498 },
  { city: 'Ibadan', country: 'NG', lat: 7.3775, lng: 3.947 },
  { city: 'Accra', country: 'GH', lat: 5.6037, lng: -0.187 },
  { city: 'London', country: 'GB', lat: 51.5072, lng: -0.1276 },
];

/** Nearest city from a small table; good enough for dev, seed data and tests. */
@Injectable()
export class FakeGeocoderProvider extends GeocoderProvider {
  reverse(lat: number, lng: number): Promise<ReverseGeocodeResult> {
    let best = CITIES[0];
    let bestDist = Infinity;
    for (const c of CITIES) {
      const d = (c.lat - lat) ** 2 + (c.lng - lng) ** 2;
      if (d < bestDist) [best, bestDist] = [c, d];
    }
    return Promise.resolve({ city: best.city, country: best.country });
  }
}
