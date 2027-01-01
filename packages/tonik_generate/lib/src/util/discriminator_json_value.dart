import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';

/// Whether [member] declares its [discriminator] property as a boolean and is
/// selected by `true` or `false`.
bool hasBooleanDiscriminator(DiscriminatedModel member, String? discriminator) {
  final value = member.discriminatorValue;
  return discriminator != null &&
      (value == 'true' || value == 'false') &&
      _declaresBoolean(member.model, discriminator);
}

/// The code for the discriminator value that [member] has in JSON.
String discriminatorJsonCode(DiscriminatedModel member, String? discriminator) {
  final value = member.discriminatorValue;
  if (value == null) return 'null';
  return hasBooleanDiscriminator(member, discriminator)
      ? value
      : specLiteralStringCode(value);
}

bool _declaresBoolean(Model model, String propertyName) =>
    switch (model.resolved) {
      ClassModel(:final properties) => properties.any(
        (p) => p.name == propertyName && p.model.resolved is BooleanModel,
      ),
      AllOfModel(:final models) => models.any(
        (m) => _declaresBoolean(m, propertyName),
      ),
      _ => false,
    };
