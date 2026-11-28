import type { FilterQuery, Model, SortOrder } from 'mongoose';
import { z } from 'zod';

export const MAX_PAGE_SIZE = 50;

export const paginationSchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(MAX_PAGE_SIZE).default(20),
});

export type Pagination = z.infer<typeof paginationSchema>;

export interface Page<T> {
  items: T[];
  page: number;
  limit: number;
  total: number;
}

export function escapeRegex(value: string): string {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

export async function paginate<T>(
  model: Model<T>,
  filter: FilterQuery<T>,
  page: number,
  limit: number,
  sort: Record<string, SortOrder> = { createdAt: -1 },
): Promise<Page<T>> {
  const [documents, total] = await Promise.all([
    model.find(filter).sort(sort).skip((page - 1) * limit).limit(limit).lean().exec(),
    model.countDocuments(filter).exec(),
  ]);

  return { items: documents as unknown as T[], page, limit, total };
}
