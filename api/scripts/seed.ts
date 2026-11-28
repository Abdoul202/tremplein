import mongoose from 'mongoose';
import { env } from '../src/config/env';
import { hashPassword } from '../src/shared/password';
import { ApplicationModel } from '../src/modules/applications/application.model';
import { CompanyModel } from '../src/modules/companies/company.model';
import { InterviewModel } from '../src/modules/interviews/interview.model';
import { OfferModel } from '../src/modules/offers/offer.model';
import { UserModel } from '../src/modules/users/user.model';

const demoPassword = 'Demo1234!';

const offerDemos = [
  { title: 'Stage backend Node.js', field: 'Development', city: 'Paris', durationMonths: 6, status: 'validated' },
  { title: 'Stage mobile Flutter', field: 'Mobile', city: 'Lyon', durationMonths: 4, status: 'published' },
  { title: 'Alternance data analyst', field: 'Data', city: 'Paris', durationMonths: 12, status: 'published' },
  { title: 'Stage DevOps cloud', field: 'Development', city: 'Nantes', durationMonths: 6, status: 'validated' },
  { title: 'Stage UX design', field: 'Design', city: 'Paris', durationMonths: 5, status: 'published' },
  { title: 'Stage cybersécurité', field: 'Security', city: 'Bordeaux', durationMonths: 6, status: 'published' },
  { title: 'Alternance finance', field: 'Finance', city: 'Lille', durationMonths: 12, status: 'closed' },
  { title: 'Stage marketing digital', field: 'Marketing', city: 'Toulouse', durationMonths: 4, status: 'draft' },
] as const;

const applicationDemos = [
  { offerIndex: 0, status: 'reviewing', coverLetter: 'Motivated backend candidate' },
  { offerIndex: 1, status: 'applied', coverLetter: 'Mobile development interests me' },
  { offerIndex: 2, status: 'interview', coverLetter: 'Data analysis experience' },
  { offerIndex: 3, status: 'interview', coverLetter: 'Cloud and DevOps practice' },
  { offerIndex: 4, status: 'offer', coverLetter: 'Design portfolio available' },
  { offerIndex: 5, status: 'applied', coverLetter: 'Security project experience' },
] as const;

const interviewDemos = [
  { offerIndex: 2, status: 'proposed', mode: 'remote', days: 5 },
  { offerIndex: 3, status: 'confirmed', mode: 'onsite', days: 9, location: 'Paris' },
] as const;

async function main(): Promise<void> {
  await mongoose.connect(env.mongodbUri);
  const passwordHash = await hashPassword(demoPassword);

  const student = await UserModel.findOneAndUpdate(
    { email: 'student@interntrack.test' },
    {
      $setOnInsert: {
        email: 'student@interntrack.test',
        passwordHash,
        fullName: 'Demo Student',
        role: 'student',
        tokenVersion: 0,
      },
    },
    { upsert: true, new: true },
  ).exec();

  const coordinator = await UserModel.findOneAndUpdate(
    { email: 'coordinator@interntrack.test' },
    {
      $setOnInsert: {
        email: 'coordinator@interntrack.test',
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
        description: 'Demo company for the InternTrack feature-complete API',
        recruiterIds: [],
        createdBy: coordinator?._id,
      },
    },
    { upsert: true, new: true },
  ).exec();

  const recruiter = await UserModel.findOneAndUpdate(
    { email: 'recruiter@interntrack.test' },
    {
      $setOnInsert: {
        email: 'recruiter@interntrack.test',
        passwordHash,
        fullName: 'Demo Recruiter',
        role: 'recruiter',
        companyId: company?._id,
        tokenVersion: 0,
      },
    },
    { upsert: true, new: true },
  ).exec();

  if (!student || !recruiter || !coordinator || !company) {
    throw new Error('Seed failed to create demo accounts');
  }

  if (!company.recruiterIds.some((id) => id.equals(recruiter._id))) {
    await CompanyModel.updateOne({ _id: company._id }, { $addToSet: { recruiterIds: recruiter._id } }).exec();
  }

  const offers = [];
  for (const demo of offerDemos) {
    await OfferModel.updateOne(
      { title: demo.title, companyId: company._id },
      {
        $setOnInsert: {
          ...demo,
          companyId: company._id,
          companyName: company.name,
          description: `${demo.title} - demo offer created by the seed script`,
          createdBy: recruiter._id,
        },
      },
      { upsert: true },
    ).exec();

    const offer = await OfferModel.findOne({ title: demo.title, companyId: company._id }).lean().exec();
    if (offer) {
      offers.push(offer);
    }
  }

  const applications = [];
  for (const demo of applicationDemos) {
    const offer = offers[demo.offerIndex];
    if (!offer) {
      continue;
    }

    await ApplicationModel.updateOne(
      { offerId: offer._id, studentId: student._id },
      {
        $setOnInsert: {
          offerId: offer._id,
          companyId: offer.companyId,
          studentId: student._id,
          cvUrl: 'https://example.interntrack.test/cv/demo-student.pdf',
          cvKey: 'cv/demo-student.pdf',
          coverLetter: demo.coverLetter,
          status: demo.status,
        },
      },
      { upsert: true },
    ).exec();

    const application = await ApplicationModel.findOne({ offerId: offer._id, studentId: student._id })
      .lean()
      .exec();
    if (application) {
      applications.push(application);
    }
  }

  let interviews = 0;
  for (const demo of interviewDemos) {
    const offer = offers[demo.offerIndex];
    if (!offer) {
      continue;
    }

    const application = await ApplicationModel.findOne({ offerId: offer._id, studentId: student._id })
      .lean()
      .exec();
    if (!application) {
      continue;
    }

    await InterviewModel.updateOne(
      { applicationId: application._id, status: demo.status },
      {
        $setOnInsert: {
          applicationId: application._id,
          companyId: application.companyId,
          scheduledAt: new Date(Date.now() + demo.days * 24 * 60 * 60 * 1000),
          mode: demo.mode,
          ...('location' in demo ? { location: demo.location } : {}),
          note: 'Demo interview',
          status: demo.status,
          createdBy: recruiter._id,
        },
      },
      { upsert: true },
    ).exec();
    interviews += 1;
  }

  console.log(
    `Seed complete: 3 users, 1 company, ${offers.length} offers, ${applications.length} applications, ${interviews} interviews`,
  );
  console.log(`student@interntrack.test / ${demoPassword} (student)`);
  console.log(`recruiter@interntrack.test / ${demoPassword} (recruiter)`);
  console.log(`coordinator@interntrack.test / ${demoPassword} (coordinator)`);
}

main()
  .catch((error: unknown) => {
    console.error('Seed failed:', error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await mongoose.disconnect();
  });
