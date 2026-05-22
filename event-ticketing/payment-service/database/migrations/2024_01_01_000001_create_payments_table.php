<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up() {
        Schema::create('payments', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('booking_id');
            $table->unsignedBigInteger('user_id');
            $table->unsignedBigInteger('event_id');
            $table->decimal('amount', 10, 2);
            $table->string('status')->default('success');
            $table->string('transaction_ref');
            $table->timestamps();
        });
    }

    public function down() {
        Schema::dropIfExists('payments');
    }
};