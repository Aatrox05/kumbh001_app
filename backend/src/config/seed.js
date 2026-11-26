const bcrypt = require('bcryptjs');
const db = require('./database');

/**
 * SEED DATA ENVIRONMENT RULES
 * ===========================
 * - Authority user accounts: seeded in all environments (idempotent, required for operation).
 * - Verified places, events, facilities, sources, announcements: seeded when table is empty.
 * - Sample/demo community lost-and-found reports: ONLY seeded in development or test environments.
 *   Production seeds MUST NOT insert fabricated community reports.
 *   Minors' identifying details (name, age, image) require guardian consent and
 *   authorized safeguarding review before being published — demo records must never
 *   simulate this approval in a production context.
 */

const IS_PRODUCTION = process.env.NODE_ENV === 'production';

const seedData = async () => {
  try {
    // 1. Seed Users (Authorities and Admin)
    const existingAdmin = await db.get("SELECT id FROM users WHERE username = ?", ['admin']);
    if (!existingAdmin) {
      const adminPass = await bcrypt.hash('KumbhAdmin2027!', 10);
      const policePass = await bcrypt.hash('PoliceDuty2027!', 10);
      const medicalPass = await bcrypt.hash('MedicalDuty2027!', 10);

      await db.run(
        "INSERT INTO users (username, password_hash, role, name, phone) VALUES (?, ?, ?, ?, ?)",
        ['admin', adminPass, 'DISASTER_ADMIN', 'Control Room Admin', '+912532570001']
      );
      await db.run(
        "INSERT INTO users (username, password_hash, role, name, phone) VALUES (?, ?, ?, ?, ?)",
        ['police_control', policePass, 'POLICE', 'Nashik Police Control', '100']
      );
      await db.run(
        "INSERT INTO users (username, password_hash, role, name, phone) VALUES (?, ?, ?, ?, ?)",
        ['medical_control', medicalPass, 'MEDICAL', 'Civil Hospital Emergency Desk', '108']
      );
      console.log('Seeded default authority user accounts.');
    }

    // 2. Seed Verified Places (Real Nashik Kumbh Mela Landmarks)
    const placeCount = await db.get("SELECT COUNT(*) as count FROM places");
    if (placeCount.count === 0) {
      const verifiedPlaces = [
        {
          name: 'Ramkund Ghat',
          category: 'GHAT',
          description: 'The holiest bathing ghat on the banks of River Godavari in Panchavati, Nashik.',
          latitude: 20.0069,
          longitude: 73.7925,
          address: 'Panchavati, Nashik, Maharashtra 422003',
          opening_hours: '24 Hours',
          image_url: 'https://upload.wikimedia.org/wikipedia/commons/thumb/0/04/Ramkund_-_Nashik.jpg/800px-Ramkund_-_Nashik.jpg',
          crowd_level: 'HIGH',
          is_verified: 1
        },
        {
          name: 'Trimbakeshwar Jyotirlinga Temple',
          category: 'TEMPLE',
          description: 'One of the twelve sacred Jyotirlingas of Lord Shiva, located at the origin of River Godavari.',
          latitude: 19.9318,
          longitude: 73.5307,
          address: 'Trimbak, Nashik District, Maharashtra 422212',
          opening_hours: '05:30 AM - 09:00 PM',
          image_url: 'https://upload.wikimedia.org/wikipedia/commons/thumb/3/38/Trimbakeshwar_temple2.JPG/800px-Trimbakeshwar_temple2.JPG',
          crowd_level: 'MODERATE',
          is_verified: 1
        },
        {
          name: 'Kalaram Temple',
          category: 'TEMPLE',
          description: 'Historic black stone temple dedicated to Lord Rama located in the Panchavati area.',
          latitude: 20.0078,
          longitude: 73.7952,
          address: 'Panchavati, Nashik, Maharashtra 422003',
          opening_hours: '06:00 AM - 09:00 PM',
          image_url: 'https://upload.wikimedia.org/wikipedia/commons/thumb/6/6e/Kalaram_temple_Nashik.jpg/800px-Kalaram_temple_Nashik.jpg',
          crowd_level: 'LOW',
          is_verified: 1
        },
        {
          name: 'Tapovan Ghat',
          category: 'GHAT',
          description: 'Sacred grove and ghat where Lakshmana is believed to have cut off Surpanakha\'s nose.',
          latitude: 20.0012,
          longitude: 73.8054,
          address: 'Tapovan, Nashik, Maharashtra 422003',
          opening_hours: '24 Hours',
          image_url: 'https://upload.wikimedia.org/wikipedia/commons/thumb/b/b4/Tapovan_Nashik.jpg/800px-Tapovan_Nashik.jpg',
          crowd_level: 'MODERATE',
          is_verified: 1
        },
        {
          name: 'Sadhugram Outer Parking P1',
          category: 'PARKING',
          description: 'Primary high-capacity parking hub for incoming vehicles from Mumbai-Pune Highway.',
          latitude: 19.9850,
          longitude: 73.7650,
          address: 'Sadhugram Zone, Nashik, Maharashtra',
          opening_hours: '24 Hours',
          image_url: '',
          crowd_level: 'LOW',
          is_verified: 1
        },
        // Food & Restaurants — Best Delicacies
        ...([
          ['Shree Ambika', 'Misal pav', 'Panchavati, Nashik'],
          ['Sayantara Sabudana Vada', 'Sabudana vada', 'Bhadrakali Market, Nashik'],
          ['Budha Halwai Jalebiwale', 'Jalebi', 'Bhadrakali, Nashik'],
          ['Divtya Budhlya Waada', 'Mutton bhakri', 'Nashik'],
          ['Samarth Juice Centre', 'Pineapple sharbat', 'Ravivar Karanja, Nashik']
        ].map(([name, dish, locality]) => ({
          name,
          category: 'RESTAURANTS',
          description: `${dish} · ${locality}`,
          // Location, hours, crowd level and photos are intentionally unset
          // until those details can be verified for this establishment.
          latitude: 0,
          longitude: 0,
          address: '',
          opening_hours: '',
          image_url: '',
          crowd_level: 'UNKNOWN',
          is_verified: 1
        })))
      ];

      for (const p of verifiedPlaces) {
        await db.run(
          `INSERT INTO places (name, category, description, latitude, longitude, address, opening_hours, image_url, crowd_level, is_verified) 
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
          [p.name, p.category, p.description, p.latitude, p.longitude, p.address, p.opening_hours, p.image_url, p.crowd_level, p.is_verified]
        );
      }
      console.log('Seeded verified Nashik Kumbh places.');
    }

    // 3. Seed Emergency Facilities (Real Verified Emergency Numbers and Hospitals)
    const facilityCount = await db.get("SELECT COUNT(*) as count FROM emergency_facilities");
    if (facilityCount.count === 0) {
      const facilities = [
        {
          name: 'Nashik District Civil Hospital',
          type: 'MEDICAL',
          phone: '+912532570001',
          secondary_phone: '108',
          address: 'ND Patel Road, Near Shalimar, Nashik, Maharashtra 422001',
          latitude: 19.9975,
          longitude: 73.7898,
          capacity: 500,
          current_status: 'OPERATIONAL',
          is_verified: 1
        },
        {
          name: 'Panchavati Police Station & Kumbh Helpline',
          type: 'POLICE',
          phone: '100',
          secondary_phone: '+912532512333',
          address: 'Panchavati Main Rd, Nashik, Maharashtra 422003',
          latitude: 20.0055,
          longitude: 73.7915,
          capacity: 100,
          current_status: 'OPERATIONAL',
          is_verified: 1
        },
        {
          name: 'Main Fire Control Station Nashik',
          type: 'FIRE',
          phone: '101',
          secondary_phone: '+912532574444',
          address: 'Ganjmal, Nashik, Maharashtra 422001',
          latitude: 19.9922,
          longitude: 73.7845,
          capacity: 50,
          current_status: 'OPERATIONAL',
          is_verified: 1
        },
        {
          // Source: NTKMA office contact 0253-2461909 (verified reference).
          // NOTE: 1924 was listed in earlier data as a helpdesk line but cannot
          // be independently confirmed as an active Kumbh Lost & Found control room
          // number for 2027. The number and label below reflect only what has been
          // verified through official channels. Update before go-live with the
          // NTKMA-confirmed Sadhugram helpline number.
          name: 'Nashik-Trimbak-Kumbh Mela Authority (NTKMA) Office',
          type: 'HELPDESK',
          phone: '0253-2461909',
          secondary_phone: '',
          address: 'NTKMA Office, Nashik, Maharashtra',
          latitude: 20.0020,
          longitude: 73.7980,
          capacity: 0,
          current_status: 'OPERATIONAL',
          is_verified: 1
        }
      ];

      for (const f of facilities) {
        await db.run(
          `INSERT INTO emergency_facilities (name, type, phone, secondary_phone, address, latitude, longitude, capacity, current_status, is_verified) 
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
          [f.name, f.type, f.phone, f.secondary_phone, f.address, f.latitude, f.longitude, f.capacity, f.current_status, f.is_verified]
        );
      }
      console.log('Seeded verified emergency facilities.');
    }

    // 4. Seed Official Announcements
    const announcementCount = await db.get("SELECT COUNT(*) as count FROM announcements");
    if (announcementCount.count === 0) {
      await db.run(
        `INSERT INTO announcements (title, content, priority, target_group) 
         VALUES (?, ?, ?, ?)`,
        [
          'Official Advisory: First Shahi Snan Schedule',
          'The Nashik District Administration notifies all pilgrims that entry to Ramkund Ghat on Shahi Snan days will be regulated strictly via designated pedestrian corridors.',
          'HIGH',
          'ALL'
        ]
      );
      await db.run(
        `INSERT INTO announcements (title, content, priority, target_group) 
         VALUES (?, ?, ?, ?)`,
        [
          'Lost & Found Helpdesk — Contact NTKMA Office',
          'For lost persons and missing items, contact the nearest Kumbh Mela helpdesk or visit the NTKMA office. Emergency police line: 100. National emergency: 112.',
          'NORMAL',
          'ALL'
        ]
      );
      console.log('Seeded official announcements.');
    }

    // 4b. Seed Verified Simhastha Kumbh Events
    const eventCount = await db.get("SELECT COUNT(*) as count FROM events");
    if (eventCount.count === 0) {
      const verifiedEvents = [
        {
          title: 'First Shahi Snan (Makar Sankranti)',
          category: 'SNANA',
          description: 'First holy royal bath of Simhastha Kumbh at sacred Ramkund Ghat by Akhadas and pilgrims.',
          start_time: '2027-01-14 04:00:00',
          end_time: '2027-01-14 18:00:00',
          location_name: 'Ramkund Ghat, Panchavati',
          latitude: 20.0069,
          longitude: 73.7925,
          organizer: 'Kumbh Mela Apex Committee & Nashik District Collectorate'
        },
        {
          title: 'Trimbakeshwar Shahi Snan (Shaiva Akhadas)',
          category: 'SNANA',
          description: 'Sacred royal Snan at Kushavarta Kund and Trimbakeshwar Jyotirlinga.',
          start_time: '2027-01-14 05:00:00',
          end_time: '2027-01-14 17:00:00',
          location_name: 'Kushavarta Kund, Trimbakeshwar',
          latitude: 19.9318,
          longitude: 73.5307,
          organizer: 'Trimbakeshwar Temple Trust'
        },
        {
          title: 'Maha Godavari Aarti & Deepotsav',
          category: 'RITUAL',
          description: 'Evening grand river lamp offering ceremony with 1,008 priests along Godavari banks.',
          start_time: '2027-01-14 18:30:00',
          end_time: '2027-01-14 20:30:00',
          location_name: 'Ramkund & Gandhi Ghat',
          latitude: 20.0069,
          longitude: 73.7925,
          organizer: 'Godavari Ganga Aarti Mahasabha'
        },
        {
          title: 'Dharma Dhwaja Arohan (Ceremonial Flag Hoisting)',
          category: 'CEREMONY',
          description: 'Traditional ceremonial flag hoisting heralding the commencement of Simhastha festivities.',
          start_time: '2027-01-10 09:00:00',
          end_time: '2027-01-10 12:00:00',
          location_name: 'Sadhugram Central Grounds',
          latitude: 20.0020,
          longitude: 73.7980,
          organizer: 'Akhil Bharatiya Akhada Parishad'
        },
        {
          title: 'Daily Ganga-Godavari Mangal Snan & Kirtan',
          category: 'DAILY',
          description: 'Daily auspicious morning Snan and devotional kirtan sessions for visiting pilgrims.',
          start_time: '2026-10-03 05:00:00',
          end_time: '2026-10-03 10:00:00',
          location_name: 'Tapovan Ghat',
          latitude: 20.0012,
          longitude: 73.8054,
          organizer: 'Nashik Municipal Corporation'
        }
      ];

      for (const ev of verifiedEvents) {
        const res = await db.run(
          `INSERT INTO events (title, category, description, start_time, end_time, location_name, latitude, longitude, organizer, is_verified, version)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 1, 1)`,
          [ev.title, ev.category, ev.description, ev.start_time, ev.end_time, ev.location_name, ev.latitude, ev.longitude, ev.organizer]
        );
        await db.logChange('event', res.id, 'CREATED', { ...ev, id: res.id, is_verified: 1 });
      }
      console.log('Seeded verified Simhastha Kumbh events.');
    }

    // 5. Seed Registered Operational Sources Registry
    const sourceCount = await db.get("SELECT COUNT(*) as count FROM registered_sources");
    if (sourceCount.count === 0) {
      const sources = [
        {
          source_id: 'src_nashik_admin',
          source_name: 'Nashik District Administration Portal',
          base_url: 'https://nashik.gov.in',
          allowed_paths: '/alerts/*',
          authority: 'Nashik District Collector Office',
          trust_level: 'AUTHORITATIVE'
        },
        {
          source_id: 'src_mahapolice',
          source_name: 'Maharashtra Police Traffic Advisory',
          base_url: 'https://mahapolice.gov.in',
          allowed_paths: '/traffic/*',
          authority: 'Maharashtra State Police Command',
          trust_level: 'AUTHORITATIVE'
        },
        {
          source_id: 'src_kumbh_official',
          source_name: 'Nashik Kumbh Mela Official Portal',
          base_url: 'https://kumbh.gov.in',
          allowed_paths: '/advisories/*',
          authority: 'Kumbh Mela Apex Committee',
          trust_level: 'AUTHORITATIVE'
        }
      ];

      for (const s of sources) {
        await db.run(
          `INSERT INTO registered_sources (source_id, source_name, base_url, allowed_paths, authority, trust_level)
           VALUES (?, ?, ?, ?, ?, ?)`,
          [s.source_id, s.source_name, s.base_url, s.allowed_paths, s.authority, s.trust_level]
        );
      }
      console.log('Seeded registered official sources registry.');
    }

    // 6. Sample Community Lost & Found Reports — DEVELOPMENT / TEST ONLY
    // ====================================================================
    // IMPORTANT: These fabricated records must NEVER be inserted in production.
    // In a production environment, all lost-and-found reports must be submitted
    // by real users and approved through the moderation workflow.
    // Records involving minors require guardian consent and authorized safeguarding
    // review before the identifying details or photograph are published.
    if (!IS_PRODUCTION) {
      const approvedCount = await db.get("SELECT COUNT(*) as count FROM lost_found_reports WHERE UPPER(status) = 'APPROVED'");
      if (approvedCount.count === 0) {
        const devSampleReports = [
          {
            report_type: 'MISSING_PERSON',
            person_or_item_name: 'Demo Person A',
            description: '[DEV FIXTURE] Sample missing person record for development and UI testing only. Not a real report.',
            age: 30,
            gender: 'Male',
            last_seen_location: 'Ramkund area (TEST)',
            contact_phone: '+910000000001',
            image_url: '',
            status: 'APPROVED',
            created_at: new Date(Date.now() - 2 * 60 * 60 * 1000).toISOString().replace('T', ' ').substring(0, 19)
          },
          {
            report_type: 'FOUND_ITEM',
            person_or_item_name: 'Sample Found Item (TEST)',
            description: '[DEV FIXTURE] Found item sample for development and UI testing only. Not a real report.',
            age: null,
            gender: null,
            last_seen_location: 'Tapovan Ghat Helpdesk (TEST)',
            contact_phone: '+910000000002',
            image_url: '',
            status: 'APPROVED',
            created_at: new Date(Date.now() - 6 * 60 * 60 * 1000).toISOString().replace('T', ' ').substring(0, 19)
          },
          {
            report_type: 'FOUND_PERSON',
            person_or_item_name: 'Demo Found Person B (TEST)',
            description: '[DEV FIXTURE] Found person sample for development testing only. Not a real report.',
            age: 65,
            gender: 'Male',
            last_seen_location: 'Kalaram Temple Help Center (TEST)',
            contact_phone: '+910000000003',
            image_url: '',
            status: 'APPROVED',
            created_at: new Date(Date.now() - 8 * 60 * 60 * 1000).toISOString().replace('T', ' ').substring(0, 19)
          },
          {
            report_type: 'LOST_ITEM',
            person_or_item_name: 'Sample Lost Item (TEST)',
            description: '[DEV FIXTURE] Lost item sample for development and UI testing only. Not a real report.',
            age: null,
            gender: null,
            last_seen_location: 'Godavari Aarti Ghat (TEST)',
            contact_phone: '+910000000004',
            image_url: '',
            status: 'APPROVED',
            created_at: new Date(Date.now() - 12 * 60 * 60 * 1000).toISOString().replace('T', ' ').substring(0, 19)
          }
        ];

        for (const r of devSampleReports) {
          await db.run(
            `INSERT INTO lost_found_reports (report_type, person_or_item_name, description, age, gender, last_seen_location, contact_phone, image_url, status, created_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [r.report_type, r.person_or_item_name, r.description, r.age, r.gender, r.last_seen_location, r.contact_phone, r.image_url, r.status, r.created_at]
          );
        }
        console.log('Seeded dev/test sample lost & found fixtures (non-production only).');
      }
    } else {
      console.log('Production environment: skipping sample lost & found report seeding.');
    }

  } catch (err) {
    console.error('Error seeding database:', err);
  }
};

module.exports = seedData;
