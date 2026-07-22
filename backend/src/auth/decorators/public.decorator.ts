import { SetMetadata } from '@nestjs/common';

export const IS_PUBLIC_KEY = 'isPublic';
export const Public = () => SetMetadata(IS_PUBLIC_KEY, true);

export const SKIP_APPROVAL_KEY = 'skipApproval';
export const SkipApproval = () => SetMetadata(SKIP_APPROVAL_KEY, true);
