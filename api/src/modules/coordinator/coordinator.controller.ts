import type { RequestHandler } from 'express';
import { z } from 'zod';
import { asyncHandler } from '../../shared/asyncHandler';
import { readValidated } from '../../shared/validate';
import * as service from './coordinator.service';
import { placementsQuerySchema } from './schema';

export const placements: RequestHandler = asyncHandler(async (_req, res) => {
  const query = readValidated<z.infer<typeof placementsQuerySchema>>(res, 'query');
  res.json(await service.getPlacements(query));
});
