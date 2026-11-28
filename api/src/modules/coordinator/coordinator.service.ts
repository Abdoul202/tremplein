import { Types, type PipelineStage } from 'mongoose';
import type { Page } from '../../shared/pagination';
import { ApplicationModel, type ApplicationStatus } from '../applications/application.model';

export interface PlacementsQuery {
  page: number;
  limit: number;
  status?: ApplicationStatus;
  companyId?: string;
}

export interface PlacementRow {
  companyId: string;
  companyName: string;
  status: ApplicationStatus;
  count: number;
}

interface PlacementFacet {
  items: PlacementRow[];
  total: { value: number }[];
}

export async function getPlacements(query: PlacementsQuery): Promise<Page<PlacementRow>> {
  const match: Record<string, unknown> = {};

  if (query.status) {
    match.status = query.status;
  }
  if (query.companyId) {
    match.companyId = new Types.ObjectId(query.companyId);
  }

  const grouped: PipelineStage[] = [
    { $match: match },
    { $group: { _id: { companyId: '$companyId', status: '$status' }, count: { $sum: 1 } } },
    { $lookup: { from: 'companies', localField: '_id.companyId', foreignField: '_id', as: 'company' } },
    { $unwind: { path: '$company', preserveNullAndEmptyArrays: true } },
    {
      $project: {
        _id: 0,
        companyId: { $toString: '$_id.companyId' },
        companyName: { $ifNull: ['$company.name', 'Unknown'] },
        status: '$_id.status',
        count: 1,
      },
    },
    { $sort: { companyName: 1, status: 1 } },
  ];

  const pipeline: PipelineStage[] = [
    ...grouped,
    {
      $facet: {
        items: [{ $skip: (query.page - 1) * query.limit }, { $limit: query.limit }],
        total: [{ $count: 'value' }],
      },
    },
  ];

  const [facet] = await ApplicationModel.aggregate<PlacementFacet>(pipeline).exec();

  return {
    items: facet?.items ?? [],
    page: query.page,
    limit: query.limit,
    total: facet?.total[0]?.value ?? 0,
  };
}
