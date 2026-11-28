import type { RequestHandler } from 'express';
import { z } from 'zod';
import { asyncHandler } from '../../shared/asyncHandler';
import { currentUser } from '../../shared/auth';
import { readValidated } from '../../shared/validate';
import * as service from './offers.service';
import { createOfferSchema, listOffersQuerySchema, offerIdParamsSchema, updateOfferSchema } from './schema';

export const list: RequestHandler = asyncHandler(async (req, res) => {
  const query = readValidated<z.infer<typeof listOffersQuerySchema>>(res, 'query');
  res.json(await service.listOffers(query, currentUser(req)));
});

export const detail: RequestHandler = asyncHandler(async (_req, res) => {
  const params = readValidated<z.infer<typeof offerIdParamsSchema>>(res, 'params');
  res.json(await service.getOffer(params.id));
});

export const create: RequestHandler = asyncHandler(async (req, res) => {
  const input = readValidated<z.infer<typeof createOfferSchema>>(res, 'body');
  res.status(201).json(await service.createOffer(input, currentUser(req)));
});

export const update: RequestHandler = asyncHandler(async (req, res) => {
  const params = readValidated<z.infer<typeof offerIdParamsSchema>>(res, 'params');
  const input = readValidated<z.infer<typeof updateOfferSchema>>(res, 'body');
  res.json(await service.updateOffer(params.id, input, currentUser(req)));
});

export const remove: RequestHandler = asyncHandler(async (req, res) => {
  const params = readValidated<z.infer<typeof offerIdParamsSchema>>(res, 'params');
  await service.deleteOffer(params.id, currentUser(req));
  res.status(204).end();
});

export const validate: RequestHandler = asyncHandler(async (_req, res) => {
  const params = readValidated<z.infer<typeof offerIdParamsSchema>>(res, 'params');
  res.json(await service.validateOffer(params.id));
});
