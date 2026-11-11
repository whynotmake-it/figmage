// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'typography.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Typography {

 String get fontFamily; String? get fontFamilyPostScriptName; double get fontSize; int get fontWeight; TextDecoration get decoration; FontStyle get fontStyle; double get letterSpacing; double get wordSpacing;/// The line height as a multiple of [fontSize].
///
/// `null` means the source specified no line height, so Flutter uses the
/// font's own metrics - the equivalent of Figma's automatic line height.
 double? get height;
/// Create a copy of Typography
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TypographyCopyWith<Typography> get copyWith => _$TypographyCopyWithImpl<Typography>(this as Typography, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Typography;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Typography&&(identical(other.fontFamily, _this.fontFamily) || other.fontFamily == _this.fontFamily)&&(identical(other.fontFamilyPostScriptName, _this.fontFamilyPostScriptName) || other.fontFamilyPostScriptName == _this.fontFamilyPostScriptName)&&(identical(other.fontSize, _this.fontSize) || other.fontSize == _this.fontSize)&&(identical(other.fontWeight, _this.fontWeight) || other.fontWeight == _this.fontWeight)&&(identical(other.decoration, _this.decoration) || other.decoration == _this.decoration)&&(identical(other.fontStyle, _this.fontStyle) || other.fontStyle == _this.fontStyle)&&(identical(other.letterSpacing, _this.letterSpacing) || other.letterSpacing == _this.letterSpacing)&&(identical(other.wordSpacing, _this.wordSpacing) || other.wordSpacing == _this.wordSpacing)&&(identical(other.height, _this.height) || other.height == _this.height));
}


@override
int get hashCode {
  final _this = this as Typography;
  return Object.hash(runtimeType,_this.fontFamily,_this.fontFamilyPostScriptName,_this.fontSize,_this.fontWeight,_this.decoration,_this.fontStyle,_this.letterSpacing,_this.wordSpacing,_this.height);
}

@override
String toString() {
  final _this = this as Typography;
  return 'Typography(fontFamily: ${_this.fontFamily}, fontFamilyPostScriptName: ${_this.fontFamilyPostScriptName}, fontSize: ${_this.fontSize}, fontWeight: ${_this.fontWeight}, decoration: ${_this.decoration}, fontStyle: ${_this.fontStyle}, letterSpacing: ${_this.letterSpacing}, wordSpacing: ${_this.wordSpacing}, height: ${_this.height})';
}


}

/// @nodoc
abstract mixin class $TypographyCopyWith<$Res>  {
  factory $TypographyCopyWith(Typography value, $Res Function(Typography) _then) = _$TypographyCopyWithImpl;
@useResult
$Res call({
 String fontFamily, String? fontFamilyPostScriptName, double fontSize, int fontWeight, TextDecoration decoration, FontStyle fontStyle, double letterSpacing, double wordSpacing, double? height
});




}
/// @nodoc
class _$TypographyCopyWithImpl<$Res>
    implements $TypographyCopyWith<$Res> {
  _$TypographyCopyWithImpl(this._self, this._then);

  final Typography _self;
  final $Res Function(Typography) _then;

/// Create a copy of Typography
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fontFamily = null,Object? fontFamilyPostScriptName = freezed,Object? fontSize = null,Object? fontWeight = null,Object? decoration = null,Object? fontStyle = null,Object? letterSpacing = null,Object? wordSpacing = null,Object? height = freezed,}) {
  return _then(Typography(
fontFamily: null == fontFamily ? _self.fontFamily : fontFamily // ignore: cast_nullable_to_non_nullable
as String,fontFamilyPostScriptName: freezed == fontFamilyPostScriptName ? _self.fontFamilyPostScriptName : fontFamilyPostScriptName // ignore: cast_nullable_to_non_nullable
as String?,fontSize: null == fontSize ? _self.fontSize : fontSize // ignore: cast_nullable_to_non_nullable
as double,fontWeight: null == fontWeight ? _self.fontWeight : fontWeight // ignore: cast_nullable_to_non_nullable
as int,decoration: null == decoration ? _self.decoration : decoration // ignore: cast_nullable_to_non_nullable
as TextDecoration,fontStyle: null == fontStyle ? _self.fontStyle : fontStyle // ignore: cast_nullable_to_non_nullable
as FontStyle,letterSpacing: null == letterSpacing ? _self.letterSpacing : letterSpacing // ignore: cast_nullable_to_non_nullable
as double,wordSpacing: null == wordSpacing ? _self.wordSpacing : wordSpacing // ignore: cast_nullable_to_non_nullable
as double,height: freezed == height ? _self.height : height // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

}


/// Adds pattern-matching-related methods to [Typography].
extension TypographyPatterns on Typography {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Typography value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Typography() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Typography value)  $default,){
final _that = this;
switch (_that) {
case _Typography():
return $default(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Typography value)?  $default,){
final _that = this;
switch (_that) {
case _Typography() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String fontFamily,  String? fontFamilyPostScriptName,  double fontSize,  int fontWeight,  TextDecoration decoration,  FontStyle fontStyle,  double letterSpacing,  double wordSpacing,  double? height)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Typography() when $default != null:
return $default(_that.fontFamily,_that.fontFamilyPostScriptName,_that.fontSize,_that.fontWeight,_that.decoration,_that.fontStyle,_that.letterSpacing,_that.wordSpacing,_that.height);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String fontFamily,  String? fontFamilyPostScriptName,  double fontSize,  int fontWeight,  TextDecoration decoration,  FontStyle fontStyle,  double letterSpacing,  double wordSpacing,  double? height)  $default,) {final _that = this;
switch (_that) {
case _Typography():
return $default(_that.fontFamily,_that.fontFamilyPostScriptName,_that.fontSize,_that.fontWeight,_that.decoration,_that.fontStyle,_that.letterSpacing,_that.wordSpacing,_that.height);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String fontFamily,  String? fontFamilyPostScriptName,  double fontSize,  int fontWeight,  TextDecoration decoration,  FontStyle fontStyle,  double letterSpacing,  double wordSpacing,  double? height)?  $default,) {final _that = this;
switch (_that) {
case _Typography() when $default != null:
return $default(_that.fontFamily,_that.fontFamilyPostScriptName,_that.fontSize,_that.fontWeight,_that.decoration,_that.fontStyle,_that.letterSpacing,_that.wordSpacing,_that.height);case _:
  return null;

}
}

}

/// @nodoc


class _Typography extends Typography {
  const _Typography({required this.fontFamily, required this.fontFamilyPostScriptName, required this.fontSize, this.fontWeight = 400, this.decoration = TextDecoration.none, this.fontStyle = FontStyle.normal, this.letterSpacing = 1.0, this.wordSpacing = 1.0, this.height}): super._();
  

@override final  String fontFamily;
@override final  String? fontFamilyPostScriptName;
@override final  double fontSize;
@override@JsonKey() final  int fontWeight;
@override@JsonKey() final  TextDecoration decoration;
@override@JsonKey() final  FontStyle fontStyle;
@override@JsonKey() final  double letterSpacing;
@override@JsonKey() final  double wordSpacing;
/// The line height as a multiple of [fontSize].
///
/// `null` means the source specified no line height, so Flutter uses the
/// font's own metrics - the equivalent of Figma's automatic line height.
@override final  double? height;

/// Create a copy of Typography
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TypographyCopyWith<_Typography> get copyWith => __$TypographyCopyWithImpl<_Typography>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Typography&&(identical(other.fontFamily, fontFamily) || other.fontFamily == fontFamily)&&(identical(other.fontFamilyPostScriptName, fontFamilyPostScriptName) || other.fontFamilyPostScriptName == fontFamilyPostScriptName)&&(identical(other.fontSize, fontSize) || other.fontSize == fontSize)&&(identical(other.fontWeight, fontWeight) || other.fontWeight == fontWeight)&&(identical(other.decoration, decoration) || other.decoration == decoration)&&(identical(other.fontStyle, fontStyle) || other.fontStyle == fontStyle)&&(identical(other.letterSpacing, letterSpacing) || other.letterSpacing == letterSpacing)&&(identical(other.wordSpacing, wordSpacing) || other.wordSpacing == wordSpacing)&&(identical(other.height, height) || other.height == height));
}


@override
int get hashCode {
    return Object.hash(runtimeType,fontFamily,fontFamilyPostScriptName,fontSize,fontWeight,decoration,fontStyle,letterSpacing,wordSpacing,height);
}

@override
String toString() {
    return 'Typography(fontFamily: $fontFamily, fontFamilyPostScriptName: $fontFamilyPostScriptName, fontSize: $fontSize, fontWeight: $fontWeight, decoration: $decoration, fontStyle: $fontStyle, letterSpacing: $letterSpacing, wordSpacing: $wordSpacing, height: $height)';
}


}

/// @nodoc
abstract mixin class _$TypographyCopyWith<$Res> implements $TypographyCopyWith<$Res> {
  factory _$TypographyCopyWith(_Typography value, $Res Function(_Typography) _then) = __$TypographyCopyWithImpl;
@override @useResult
$Res call({
 String fontFamily, String? fontFamilyPostScriptName, double fontSize, int fontWeight, TextDecoration decoration, FontStyle fontStyle, double letterSpacing, double wordSpacing, double? height
});




}
/// @nodoc
class __$TypographyCopyWithImpl<$Res>
    implements _$TypographyCopyWith<$Res> {
  __$TypographyCopyWithImpl(this._self, this._then);

  final _Typography _self;
  final $Res Function(_Typography) _then;

/// Create a copy of Typography
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fontFamily = null,Object? fontFamilyPostScriptName = freezed,Object? fontSize = null,Object? fontWeight = null,Object? decoration = null,Object? fontStyle = null,Object? letterSpacing = null,Object? wordSpacing = null,Object? height = freezed,}) {
  return _then(_Typography(
fontFamily: null == fontFamily ? _self.fontFamily : fontFamily // ignore: cast_nullable_to_non_nullable
as String,fontFamilyPostScriptName: freezed == fontFamilyPostScriptName ? _self.fontFamilyPostScriptName : fontFamilyPostScriptName // ignore: cast_nullable_to_non_nullable
as String?,fontSize: null == fontSize ? _self.fontSize : fontSize // ignore: cast_nullable_to_non_nullable
as double,fontWeight: null == fontWeight ? _self.fontWeight : fontWeight // ignore: cast_nullable_to_non_nullable
as int,decoration: null == decoration ? _self.decoration : decoration // ignore: cast_nullable_to_non_nullable
as TextDecoration,fontStyle: null == fontStyle ? _self.fontStyle : fontStyle // ignore: cast_nullable_to_non_nullable
as FontStyle,letterSpacing: null == letterSpacing ? _self.letterSpacing : letterSpacing // ignore: cast_nullable_to_non_nullable
as double,wordSpacing: null == wordSpacing ? _self.wordSpacing : wordSpacing // ignore: cast_nullable_to_non_nullable
as double,height: freezed == height ? _self.height : height // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}

// dart format on
