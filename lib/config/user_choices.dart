/// Choice values accepted by the backend (accounts.CustomUser), mapped to
/// the labels shown in the UI. Send the key to the API, display the value.
class UserChoices {
  UserChoices._();

  static const Map<String, String> genders = {
    'male': 'Male',
    'female': 'Female',
    'non_binary': 'Non-binary',
    'prefer_not_to_say': 'Prefer not to say',
  };

  static const Map<String, String> ethnicities = {
    'asian': 'Asian',
    'black_or_african_american': 'Black or African American',
    'hispanic_or_latino': 'Hispanic or Latino',
    'white': 'White',
    'native_american': 'Native American',
    'pacific_islander': 'Pacific Islander',
    'two_or_more_races': 'Two or more races',
    'prefer_not_to_say': 'Prefer not to say',
  };
}
