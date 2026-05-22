<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\User;
use App\Services\JwtService;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller {
    public function register(Request $request) {
        $user = User::create([
            'name' => $request->input('name'),
            'email' => $request->input('email'),
            'password' => Hash::make($request->input('password'))
        ]);

        return response()->json(["success" => true, "message" => "User regi[4D[K
registered successfully"]);
    }

    public function login(Request $request) {
        $user = User::where('email', $request->input('email'))->first();

        if (!$user || !Hash::check($request->input('password'), $user->pass[11D[K
$user->password)) {
            return response()->json(["success" => false, "message" => "Inva[5D[K
"Invalid credentials"]);
        }

        $jwtService = new JwtService();
        $payload = [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'exp' => Carbon::now()->addDays(7)->timestamp
        ];
        $token = $jwtService->encode($payload);

        return response()->json([
            "success" => true,
            "data" => [
                "token" => $token,
                "user" => $user->toArray()
            ],
            "message" => "Login successful"
        ]);
    }
}