import { createSequelize } from '../sequelize.factory';
import { Interest, Location, Profile, User, Wallet } from './index';

/**
 * Builds the model registry without a database connection. Catches broken decorators,
 * circular-import problems and association misconfiguration at unit-test time.
 */
describe('model registry', () => {
  const sequelize = createSequelize({ url: 'postgres://user:pass@localhost:5432/none' });

  afterAll(() => sequelize.close());

  it('registers every model with snake_case columns', () => {
    expect(Object.keys(sequelize.models)).toHaveLength(37);
    expect(User.getAttributes().dateOfBirth?.field).toBe('date_of_birth');
    expect(User.getTableName()).toBe('users');
  });

  it('wires user associations', () => {
    expect(Object.keys(User.associations).sort()).toEqual(
      ['interests', 'location', 'preference', 'profile', 'sensitive', 'wallet'].sort(),
    );
    expect(User.associations.profile?.target).toBe(Profile);
    expect(User.associations.wallet?.target).toBe(Wallet);
    expect(User.associations.interests?.target).toBe(Interest);
  });

  it('maps tables without updated_at correctly', () => {
    expect(Location.getAttributes().createdAt).toBeUndefined();
    expect(Location.getAttributes().updatedAt?.field).toBe('updated_at');
  });
});
