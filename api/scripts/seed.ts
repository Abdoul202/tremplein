import mongoose from 'mongoose';
import { env } from '../src/config/env';
import { hashPassword } from '../src/shared/password';
import { CompanyModel } from '../src/modules/companies/company.model';
import { OfferModel } from '../src/modules/offers/offer.model';
import { UserModel } from '../src/modules/users/user.model';

const demoPassword = 'Demo12345!';

async function main(): Promise<void> {
  await mongoose.connect(env.mongodbUri);
  const passwordHash = await hashPassword(demoPassword);

  const coordinator = await UserModel.findOneAndUpdate(
    { email: 'coordinator@interntrack.local' },
    {
      $setOnInsert: {
        email: 'coordinator@interntrack.local',
        passwordHash,
        fullName: 'Demo Coordinator',
        role: 'coordinator',
        tokenVersion: 0,
      },
    },
    { upsert: true, new: true },
  ).exec();

  const company = await CompanyModel.findOneAndUpdate(
    { name: 'InternTrack Demo' },
    {
      $setOnInsert: {
        name: 'InternTrack Demo',
        city: 'Paris',
        description: 'Demo company for the InternTrack walking skeleton',
        recruiterIds: [],
        createdBy: coordinator?._id,
      },
    },
    { upsert: true, new: true },
  ).exec();

  const recruiter = await UserModel.findOneAndUpdate(
    { email: 'recruiter@interntrack.local' },
    {
      $setOnInsert: {
        email: 'recruiter@interntrack.local',
        passwordHash,
        fullName: 'Demo Recruiter',
        role: 'recruiter',
        companyId: company?._id,
        tokenVersion: 0,
      },
    },
    { upsert: true, new: true },
  ).exec();

  await UserModel.findOneAndUpdate(
    { email: 'student@interntrack.local' },
    {
      $setOnInsert: {
        email: 'student@interntrack.local',
        passwordHash,
        fullName: 'Demo Student',
        role: 'student',
        tokenVersion: 0,
      },
    },
    { upsert: true, new: true },
  ).exec();

  if (company && recruiter && !company.recruiterIds.some((id) => id.equals(recruiter._id))) {
    await CompanyModel.updateOne({ _id: company._id }, { $addToSet: { recruiterIds: recruiter._id } }).exec();
  }

  const demos = [
    { title: 'Stage backend Node.js', field: 'Development', city: 'Paris', durationMonths: 6 },
    { title: 'Stage mobile Flutter', field: 'Mobile', city: 'Lyon', durationMonths: 4 },
    { title: 'Alternance data analyst', field: 'Data', city: 'Paris', durationMonths: 12 },
  ];

  for (const demo of demos) {
    await OfferModel.updateOne(
      { title: demo.title },
      {
        $setOnInsert: {
          ...demo,
          companyId: company?._id,
          companyName: company?.name ?? 'InternTrack Demo',
          description: `${demo.title} - demo offer created by the seed script`,
          status: 'published',
          createdBy: recruiter._id,
        },
      },
      { upsert: true },
    ).exec();
  }

  console.log('Seed complete: 3 users, 1 company, 3 offers');
}

main()
  .catch((error: unknown) => {
    console.error('Seed failed:', error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await mongoose.disconnect();
  });
