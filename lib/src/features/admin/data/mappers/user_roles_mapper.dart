import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/admin/data/mappers/user_roles_enum_converters.dart';
import 'package:playchess2earn/src/features/admin/data/models/user_roles_models.dart';
import 'package:playchess2earn/src/features/admin/domain/entities/account_roles.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/account_role.dart';
import 'package:playchess2earn/src/features/admin/domain/enums/role_change_action.dart';

import 'user_roles_mapper.auto_mappr.dart';

/// Wire shapes to entities (EG-827). Role and action words and epoch
/// milliseconds cross through the converters.
@AutoMappr(
  [
    MapType<AccountRolesModel, AccountRoles>(),
    MapType<RoleChangeModel, RoleChange>(),
  ],
  converters: [
    TypeConverter<String, AccountRole>(accountRoleFromWire),
    TypeConverter<List<String>, List<AccountRole>>(accountRolesFromWire),
    TypeConverter<String, RoleChangeAction>(roleChangeActionFromWire),
    TypeConverter<int, DateTime>(epochToDateTime),
  ],
)
class UserRolesMapper extends $UserRolesMapper {}

final _mapper = UserRolesMapper();

AccountRoles accountRolesToEntity(AccountRolesModel source) =>
    _mapper.convert<AccountRolesModel, AccountRoles>(source);

RoleChange roleChangeToEntity(RoleChangeModel source) =>
    _mapper.convert<RoleChangeModel, RoleChange>(source);
