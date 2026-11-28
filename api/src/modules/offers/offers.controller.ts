import type { RequestHandler } from 'express';
import { z } from 'zod';
import { asyncHandler } from '../../shared/asyncHandler';
import { currentUser } from '../../shared/auth';
import { readValidated } from '../../shared/validate';
import * as service from './offers.service';
import { createOfferSchema, listOffersQuerySchema, offerIdParamsSchema } from './schema';

export const list: RequestHandler = asyncHandler(async (_req, res) => {
  const query = readValidated<z.infer<typeof listOffersQuerySchema>>(res, 'query');
  res.json(await service.listOffers(query));
});

export const detail: RequestHandler = asyncHandler(async (_req, res) => {
  const params = readValidated<z.infer<typeof offerIdParamsSchema>>(res, 'params');
  res.json(await service.getOffer(params.id));
});

export const create: RequestHandler = asyncHandler(async (req, res) => {
  const input = readValidated<z.infer<typeof createOfferSchema>>(res, 'body');
  res.status(201).json(await service.createOffer(input, currentUser(req)));
});
