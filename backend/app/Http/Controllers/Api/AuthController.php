<?php
namespace App\Http\Controllers\Api;
use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller {
    public function register(Request $request) {
        $data = $request->validate(['name'=>'required|string|max:120','email'=>'required|email|max:190|unique:users,email','password'=>'required|string|min:8|confirmed']);
        $user = User::create(['name'=>$data['name'],'email'=>$data['email'],'password'=>Hash::make($data['password'])]);
        return response()->json(['user'=>$user,'token'=>$user->createToken('fittrack-mobile')->plainTextToken],201);
    }
    public function login(Request $request) {
        $data = $request->validate(['email'=>'required|email','password'=>'required|string']);
        $user = User::where('email',$data['email'])->first();
        if (!$user || !Hash::check($data['password'],$user->password)) throw ValidationException::withMessages(['email'=>['Email hoặc mật khẩu không chính xác.']]);
        return response()->json(['user'=>$user,'token'=>$user->createToken('fittrack-mobile')->plainTextToken]);
    }
    public function logout(Request $request) { $request->user()->currentAccessToken()->delete(); return response()->json(['message'=>'Đã đăng xuất']); }
    public function me(Request $request) { return response()->json(['data'=>$request->user()]); }
}
